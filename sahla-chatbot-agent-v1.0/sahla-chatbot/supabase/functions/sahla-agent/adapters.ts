// ============================================================
// ⚠️⚠️  SAHLA INTEGRATION POINT — EDIT THIS FILE  ⚠️⚠️
// ------------------------------------------------------------
// This is the ONLY file that touches YOUR existing tables
// (products, orders). Update TABLE_MAP below so the names match
// your real Supabase schema, and the whole chatbot works.
//
// FR: C'est le SEUL fichier connecté à VOS tables existantes.
//     Modifiez TABLE_MAP pour correspondre à votre vrai schéma.
// ============================================================

// deno-lint-ignore-file no-explicit-any
import type { SupabaseClient } from "jsr:@supabase/supabase-js@2";

/**
 * Map of your real table & column names.
 * Set a column to `null` if it does not exist — it will be skipped.
 */
export const TABLE_MAP = {
  products: {
    table: "products",          // your products/listings table
    id: "id",
    title: "title",             // product name column (e.g. "name", "title")
    price: "price",             // numeric price in DA
    imageUrl: "image_url",      // main image URL (Cloudflare R2 public URL)
    category: "category",       // category name/slug column, or null
    status: "status",           // publication status column, or null
    activeValue: "active",      // value meaning "visible/for sale" (e.g. "active", "approved")
    sellerName: null as string | null,  // seller display-name column if present on this table
    rating: null as string | null,      // average rating column if present
  },
  orders: {
    table: "orders",
    id: "id",
    userId: "user_id",          // buyer column — MUST reference auth.users id
    status: "status",           // e.g. pending / confirmed / shipped / delivered / cancelled
    total: "total",             // order total in DA (e.g. "total_amount")
    createdAt: "created_at",
  },
};

export interface ProductHit {
  id: string;
  title: string;
  price: number | null;
  currency: string;
  image_url: string | null;
  category?: string | null;
  seller?: string | null;
  rating?: number | null;
}

export interface OrderHit {
  id: string;
  status: string;
  total: number | null;
  currency: string;
  created_at: string;
}

function productColumns(): string {
  const m = TABLE_MAP.products;
  return [m.id, m.title, m.price, m.imageUrl, m.category, m.status, m.sellerName, m.rating]
    .filter((c): c is string => !!c)
    .join(", ");
}

function mapProduct(row: any): ProductHit {
  const m = TABLE_MAP.products;
  return {
    id: String(row[m.id]),
    title: String(row[m.title] ?? ""),
    price: row[m.price] != null ? Number(row[m.price]) : null,
    currency: "DA",
    image_url: m.imageUrl && row[m.imageUrl] ? String(row[m.imageUrl]) : null,
    category: m.category ? row[m.category] ?? null : null,
    seller: m.sellerName ? row[m.sellerName] ?? null : null,
    rating: m.rating && row[m.rating] != null ? Number(row[m.rating]) : null,
  };
}

/** Escape characters that would break a PostgREST ilike pattern. */
function likeSafe(q: string): string {
  return q.replace(/[%_,()]/g, " ").trim();
}

// ------------------------------------------------------------
// Product search — used by the search_products tool
// ------------------------------------------------------------
export async function searchProducts(
  supabase: SupabaseClient,
  params: {
    query: string;
    category?: string;
    min_price?: number;
    max_price?: number;
    limit?: number;
  },
): Promise<ProductHit[]> {
  const m = TABLE_MAP.products;
  const limit = Math.min(Math.max(params.limit ?? 6, 1), 10);
  const phrase = likeSafe(params.query ?? "");
  if (!phrase) return [];

  const run = async (pattern: string): Promise<any[]> => {
    let q = supabase.from(m.table).select(productColumns()).limit(limit);
    if (m.status) q = q.eq(m.status, m.activeValue);
    q = q.ilike(m.title, `%${pattern}%`);
    if (params.category && m.category) q = q.ilike(m.category, `%${likeSafe(params.category)}%`);
    if (params.min_price != null) q = q.gte(m.price, params.min_price);
    if (params.max_price != null) q = q.lte(m.price, params.max_price);
    const { data, error } = await q;
    if (error) throw new Error(`Product search failed: ${error.message}`);
    return data ?? [];
  };

  // 1st attempt: full phrase. 2nd attempt: words joined with % ("iphone 13" -> "%iphone%13%").
  let rows = await run(phrase);
  if (rows.length === 0 && phrase.includes(" ")) {
    rows = await run(phrase.split(/\s+/).filter((w) => w.length > 1).join("%"));
  }
  // 3rd attempt: first significant word only.
  if (rows.length === 0 && phrase.includes(" ")) {
    const first = phrase.split(/\s+/).find((w) => w.length > 2);
    if (first) rows = await run(first);
  }
  return rows.map(mapProduct);
}

// ------------------------------------------------------------
// Orders — used by the get_order_status tool
// SECURITY: always filtered by the AUTHENTICATED user id, which
// comes from the verified JWT — never from the model.
// ------------------------------------------------------------
function mapOrder(row: any): OrderHit {
  const m = TABLE_MAP.orders;
  return {
    id: String(row[m.id]),
    status: String(row[m.status] ?? "unknown"),
    total: row[m.total] != null ? Number(row[m.total]) : null,
    currency: "DA",
    created_at: String(row[m.createdAt] ?? ""),
  };
}

export async function getUserOrders(
  supabase: SupabaseClient,
  userId: string,
  limit = 5,
): Promise<OrderHit[]> {
  const m = TABLE_MAP.orders;
  const { data, error } = await supabase
    .from(m.table)
    .select([m.id, m.status, m.total, m.createdAt].join(", "))
    .eq(m.userId, userId)
    .order(m.createdAt, { ascending: false })
    .limit(limit);
  if (error) throw new Error(`Orders lookup failed: ${error.message}`);
  return (data ?? []).map(mapOrder);
}

export async function getOrderById(
  supabase: SupabaseClient,
  userId: string,
  orderId: string,
): Promise<OrderHit | null> {
  const m = TABLE_MAP.orders;
  const { data, error } = await supabase
    .from(m.table)
    .select([m.id, m.status, m.total, m.createdAt].join(", "))
    .eq(m.userId, userId)   // ownership check — do not remove
    .eq(m.id, orderId)
    .maybeSingle();
  if (error) throw new Error(`Order lookup failed: ${error.message}`);
  return data ? mapOrder(data) : null;
}
