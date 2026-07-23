// ============================================================
// Sahla Chatbot Agent — Tool definitions & execution
// ------------------------------------------------------------
// 4 tools: search_products, get_order_status, search_faqs,
// escalate_to_support. To add a new tool, see docs/CUSTOMIZATION.md.
// ============================================================

// deno-lint-ignore-file no-explicit-any
import type { SupabaseClient } from "jsr:@supabase/supabase-js@2";
import type { ToolSpec } from "./llm/provider.ts";
import {
  getOrderById,
  getUserOrders,
  type OrderHit,
  type ProductHit,
  searchProducts,
} from "./adapters.ts";
import { searchFaqs } from "./rag.ts";
import { CONFIG } from "./config.ts";

// ------------------------------------------------------------
// Context shared across one agent run. Collects rich results
// (product cards, order card, escalation) for the app UI.
// ------------------------------------------------------------
export interface AgentContext {
  supabase: SupabaseClient;
  userId: string;
  conversationId: string;
  language: string;
  // Collected for the Flutter UI (message metadata):
  products: ProductHit[] | null;
  order: OrderHit | null;
  escalated: boolean;
}

export const toolSpecs: ToolSpec[] = [
  {
    name: "search_products",
    description:
      "Search products for sale on the Sahla marketplace. Use short keyword queries (e.g. 'iphone 13', 'machine à laver', 'هاتف سامسونج'). Returns up to 10 matching products with id, title, price (DA) and image.",
    parameters: {
      type: "object",
      properties: {
        query: { type: "string", description: "Keywords to search for in product titles." },
        category: { type: "string", description: "Optional category filter (e.g. 'smartphones')." },
        min_price: { type: "number", description: "Optional minimum price in DA." },
        max_price: { type: "number", description: "Optional maximum price in DA." },
        limit: { type: "integer", description: "Max results (default 6, max 10)." },
      },
      required: ["query"],
    },
  },
  {
    name: "get_order_status",
    description:
      "Get the current user's orders. Without order_id: returns their 5 most recent orders. With order_id: returns that specific order's status. Only ever returns orders belonging to the logged-in user.",
    parameters: {
      type: "object",
      properties: {
        order_id: { type: "string", description: "Optional exact order id/number given by the user." },
      },
    },
  },
  {
    name: "search_faqs",
    description:
      "Search Sahla's official help knowledge base (delivery, payment, returns, account, selling on Sahla, general info). ALWAYS use this before answering any policy or how-to question.",
    parameters: {
      type: "object",
      properties: {
        query: { type: "string", description: "The user's question, rephrased simply." },
        language: {
          type: "string",
          enum: ["fr", "ar", "en"],
          description: "Language to prefer for the returned answers.",
        },
      },
      required: ["query"],
    },
  },
  {
    name: "escalate_to_support",
    description:
      "Escalate the conversation to Sahla's human support team. Use when the user asks for a human, has a dispute/refund/scam complaint you cannot resolve, or is very upset. Returns the official support contact details.",
    parameters: {
      type: "object",
      properties: {
        reason: { type: "string", description: "Short summary of the problem, in English." },
      },
      required: ["reason"],
    },
  },
];

// ------------------------------------------------------------
// Execution — each tool returns a JSON string for the model.
// ------------------------------------------------------------
export async function executeTool(
  name: string,
  args: Record<string, unknown>,
  ctx: AgentContext,
): Promise<string> {
  try {
    switch (name) {
      case "search_products": {
        const products = await searchProducts(ctx.supabase, {
          query: String(args.query ?? ""),
          category: args.category ? String(args.category) : undefined,
          min_price: args.min_price != null ? Number(args.min_price) : undefined,
          max_price: args.max_price != null ? Number(args.max_price) : undefined,
          limit: args.limit != null ? Number(args.limit) : undefined,
        });
        ctx.products = products.length > 0 ? products : ctx.products;
        return JSON.stringify({
          count: products.length,
          products: products.map((p) => ({
            id: p.id,
            title: p.title,
            price: p.price,
            currency: p.currency,
            category: p.category ?? undefined,
            rating: p.rating ?? undefined,
          })),
          note: products.length > 0
            ? "Rich product cards are shown to the user automatically. Mention the best matches briefly."
            : "No products found. Tell the user honestly and suggest different keywords.",
        });
      }

      case "get_order_status": {
        const orderId = args.order_id ? String(args.order_id).trim() : "";
        if (orderId) {
          const order = await getOrderById(ctx.supabase, ctx.userId, orderId);
          if (!order) {
            return JSON.stringify({
              found: false,
              note: "No order with this id belongs to this user. Ask them to double-check the order number.",
            });
          }
          ctx.order = order;
          return JSON.stringify({ found: true, order });
        }
        const orders = await getUserOrders(ctx.supabase, ctx.userId, 5);
        if (orders.length === 1) ctx.order = orders[0];
        return JSON.stringify({
          count: orders.length,
          orders,
          note: orders.length === 0
            ? "This user has no orders yet."
            : "If several orders, summarize them briefly and ask which one they mean.",
        });
      }

      case "search_faqs": {
        const language = args.language ? String(args.language) : ctx.language;
        const faqs = await searchFaqs(ctx.supabase, String(args.query ?? ""), language);
        return JSON.stringify({
          count: faqs.length,
          faqs,
          note: faqs.length === 0
            ? "Nothing found in the knowledge base. Say you are not sure and offer to contact support."
            : "Answer based ONLY on these entries, in the user's language.",
        });
      }

      case "escalate_to_support": {
        const { error } = await ctx.supabase
          .from("chatbot_conversations")
          .update({ status: "escalated", updated_at: new Date().toISOString() })
          .eq("id", ctx.conversationId);
        if (error) console.error("Failed to mark conversation escalated:", error.message);
        ctx.escalated = true;
        return JSON.stringify({
          escalated: true,
          support: { email: CONFIG.supportEmail, phone: CONFIG.supportPhone },
          note:
            "Tell the user their request was forwarded and that the support contact card is shown below your message.",
        });
      }

      default:
        return JSON.stringify({ error: `Unknown tool: ${name}` });
    }
  } catch (e) {
    console.error(`Tool ${name} failed:`, (e as Error).message);
    return JSON.stringify({
      error: `The ${name} tool failed. Apologize briefly and offer to try again or contact support.`,
    });
  }
}
