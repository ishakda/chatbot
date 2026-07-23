// ============================================================
// Sahla Chatbot Agent — FAQ embeddings generator
// ------------------------------------------------------------
// Generates vector embeddings for FAQ rows so semantic search
// works. Run it once after seeding, and again after every FAQ
// edit (with {"all": true} to re-embed everything).
//
// Deploy:  supabase functions deploy embed-faqs --no-verify-jwt
// Call:
//   curl -X POST "https://YOUR-PROJECT.supabase.co/functions/v1/embed-faqs" \
//     -H "x-admin-token: YOUR_EMBED_ADMIN_TOKEN" \
//     -H "Content-Type: application/json" \
//     -d '{"all": false}'
// ============================================================

// deno-lint-ignore-file no-explicit-any
import { createClient } from "jsr:@supabase/supabase-js@2";
import { getEmbedder } from "../sahla-agent/llm/provider.ts";

const admin = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  { auth: { persistSession: false } },
);

Deno.serve(async (req: Request) => {
  if (req.method !== "POST") {
    return new Response(JSON.stringify({ error: "Method not allowed" }), { status: 405 });
  }

  // --- Admin auth ---
  const expected = Deno.env.get("EMBED_ADMIN_TOKEN") ?? "";
  const token = req.headers.get("x-admin-token") ?? "";
  if (!expected || token !== expected) {
    return new Response(JSON.stringify({ error: "Unauthorized (bad x-admin-token)" }), {
      status: 401,
      headers: { "Content-Type": "application/json" },
    });
  }

  let all = false;
  try {
    const body = await req.json();
    all = body?.all === true;
  } catch { /* empty body is fine */ }

  let query = admin
    .from("chatbot_faqs")
    .select("id, question_fr, question_ar, answer_fr, answer_ar")
    .eq("is_active", true);
  if (!all) query = query.is("embedding", null);

  const { data: rows, error } = await query;
  if (error) {
    return new Response(JSON.stringify({ error: error.message }), {
      status: 500,
      headers: { "Content-Type": "application/json" },
    });
  }

  const embedder = getEmbedder();
  let updated = 0;
  const failures: string[] = [];

  for (const row of rows ?? []) {
    const text = [row.question_fr, row.question_ar, row.answer_fr, row.answer_ar]
      .filter(Boolean)
      .join("\n");
    try {
      const embedding = await embedder.embed(text);
      const { error: upError } = await admin
        .from("chatbot_faqs")
        .update({ embedding, updated_at: new Date().toISOString() })
        .eq("id", row.id);
      if (upError) throw new Error(upError.message);
      updated++;
    } catch (e) {
      failures.push(`${row.id}: ${(e as Error).message}`);
    }
  }

  return new Response(
    JSON.stringify({
      total: rows?.length ?? 0,
      updated,
      failed: failures.length,
      failures: failures.slice(0, 5),
    }),
    { headers: { "Content-Type": "application/json" } },
  );
});
