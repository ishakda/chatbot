// ============================================================
// Sahla Chatbot Agent — Main Edge Function (HTTP entrypoint)
// ------------------------------------------------------------
// POST /functions/v1/sahla-agent
// Headers:  Authorization: Bearer <user JWT>   (required)
//           apikey: <anon key>
// Body:     { "message": "...", "conversation_id": "uuid?" , "language": "fr|ar|en?" }
//
// Responds with Server-Sent Events (SSE):
//   event: status  data: {"tool":"search_products"}
//   event: delta   data: {"text":"..."}            (streamed answer)
//   event: done    data: {"conversation_id":"...","message_id":"...","metadata":{...}}
//   event: error   data: {"message":"..."}
//
// Deploy:  supabase functions deploy sahla-agent
// ============================================================

// deno-lint-ignore-file no-explicit-any
import { createClient } from "jsr:@supabase/supabase-js@2";
import { assertConfig, CONFIG } from "./config.ts";
import { runAgent } from "./agent.ts";
import type { AgentMessage } from "./llm/provider.ts";
import type { AgentContext } from "./tools.ts";

const CORS_HEADERS: Record<string, string> = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const admin = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  { auth: { persistSession: false } },
);

function jsonError(status: number, message: string): Response {
  return new Response(JSON.stringify({ error: message }), {
    status,
    headers: { ...CORS_HEADERS, "Content-Type": "application/json" },
  });
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response(null, { status: 204, headers: CORS_HEADERS });
  if (req.method !== "POST") return jsonError(405, "Method not allowed");

  const configError = assertConfig();
  if (configError) return jsonError(500, configError);

  // ---------- Authentication ----------
  const jwt = (req.headers.get("Authorization") ?? "").replace(/^Bearer\s+/i, "");
  if (!jwt) return jsonError(401, "Missing Authorization header");
  const { data: userData, error: authError } = await admin.auth.getUser(jwt);
  const user = userData?.user;
  if (authError || !user) return jsonError(401, "Invalid or expired session");

  // ---------- Input validation ----------
  let body: any;
  try {
    body = await req.json();
  } catch {
    return jsonError(400, "Invalid JSON body");
  }
  const message: string = (body?.message ?? "").toString().trim();
  const language: string = ["fr", "ar", "en"].includes(body?.language) ? body.language : "fr";
  let conversationId: string | null = body?.conversation_id ?? null;

  if (!message) return jsonError(400, "message is required");
  if (message.length > CONFIG.maxMessageLength) {
    return jsonError(400, `message too long (max ${CONFIG.maxMessageLength} chars)`);
  }

  // ---------- Rate limit ----------
  const oneMinuteAgo = new Date(Date.now() - 60_000).toISOString();
  const { count } = await admin
    .from("chatbot_messages")
    .select("id", { count: "exact", head: true })
    .eq("user_id", user.id)
    .eq("role", "user")
    .gte("created_at", oneMinuteAgo);
  if ((count ?? 0) >= CONFIG.rateLimitPerMinute) {
    return jsonError(429, "Too many messages, please slow down.");
  }

  // ---------- Get or create the conversation ----------
  if (conversationId) {
    const { data: conv } = await admin
      .from("chatbot_conversations")
      .select("id")
      .eq("id", conversationId)
      .eq("user_id", user.id) // ownership check
      .maybeSingle();
    if (!conv) conversationId = null;
  }
  if (!conversationId) {
    const { data: conv, error: convError } = await admin
      .from("chatbot_conversations")
      .insert({
        user_id: user.id,
        language,
        title: message.slice(0, 48),
      })
      .select("id")
      .single();
    if (convError || !conv) return jsonError(500, "Could not create conversation");
    conversationId = conv.id as string;
  }

  // ---------- Persist the user message ----------
  await admin.from("chatbot_messages").insert({
    conversation_id: conversationId,
    user_id: user.id,
    role: "user",
    content: message,
  });

  // ---------- Load recent history ----------
  const { data: historyRows } = await admin
    .from("chatbot_messages")
    .select("role, content")
    .eq("conversation_id", conversationId)
    .order("created_at", { ascending: false })
    .limit(CONFIG.maxHistoryMessages);
  const history: AgentMessage[] = (historyRows ?? [])
    .reverse()
    .map((r: any) => ({ role: r.role as "user" | "assistant", content: r.content as string }));

  // ---------- Stream the agent run as SSE ----------
  const encoder = new TextEncoder();
  const stream = new ReadableStream<Uint8Array>({
    start(controller) {
      const send = (event: string, data: unknown) => {
        controller.enqueue(encoder.encode(`event: ${event}\ndata: ${JSON.stringify(data)}\n\n`));
      };

      (async () => {
        try {
          const ctx: AgentContext = {
            supabase: admin,
            userId: user.id,
            conversationId: conversationId!,
            language,
            products: null,
            order: null,
            escalated: false,
          };

          send("status", { tool: "thinking" });

          const { text } = await runAgent(ctx, history, (toolName) => {
            send("status", { tool: toolName });
          });

          // Build metadata for rich UI cards.
          const metadata: Record<string, unknown> = {};
          if (ctx.products && ctx.products.length > 0) metadata.products = ctx.products.slice(0, 8);
          if (ctx.order) metadata.order = ctx.order;
          if (ctx.escalated) {
            metadata.escalated = true;
            metadata.support = { email: CONFIG.supportEmail, phone: CONFIG.supportPhone };
          }

          // Persist the assistant message.
          const { data: saved } = await admin
            .from("chatbot_messages")
            .insert({
              conversation_id: conversationId,
              user_id: user.id,
              role: "assistant",
              content: text,
              metadata,
            })
            .select("id")
            .single();

          await admin
            .from("chatbot_conversations")
            .update({ updated_at: new Date().toISOString() })
            .eq("id", conversationId);

          // Stream the answer with a light typewriter effect.
          const words = text.split(/(\s+)/); // keep whitespace tokens
          let buffer = "";
          let wordCount = 0;
          for (const token of words) {
            buffer += token;
            if (/\S/.test(token)) wordCount++;
            if (wordCount >= CONFIG.streamChunkWords) {
              send("delta", { text: buffer });
              buffer = "";
              wordCount = 0;
              if (CONFIG.streamDelayMs > 0) {
                await new Promise((r) => setTimeout(r, CONFIG.streamDelayMs));
              }
            }
          }
          if (buffer) send("delta", { text: buffer });

          send("done", {
            conversation_id: conversationId,
            message_id: saved?.id ?? null,
            metadata,
          });
        } catch (e) {
          console.error("Agent run failed:", e);
          send("error", { message: "Agent error — please try again." });
        } finally {
          controller.close();
        }
      })();
    },
  });

  return new Response(stream, {
    headers: {
      ...CORS_HEADERS,
      "Content-Type": "text/event-stream",
      "Cache-Control": "no-cache",
      "Connection": "keep-alive",
    },
  });
});
