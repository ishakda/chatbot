// ============================================================
// Sahla Chatbot Agent — FAQ retrieval (RAG)
// ------------------------------------------------------------
// 1. Try semantic search (pgvector + embeddings).
// 2. If embeddings are unavailable (or return nothing),
//    fall back to keyword search — so the bot works even
//    before you run the embed-faqs function.
// ============================================================

// deno-lint-ignore-file no-explicit-any
import type { SupabaseClient } from "jsr:@supabase/supabase-js@2";
import { getEmbedder } from "./llm/provider.ts";

export interface FaqHit {
  category: string;
  question: string;
  answer: string;
  similarity?: number;
}

function pickLanguage(row: any, language: string): { question: string; answer: string } {
  const ar = { question: row.question_ar, answer: row.answer_ar };
  const fr = { question: row.question_fr, answer: row.answer_fr };
  const primary = language === "ar" ? ar : fr;
  const fallback = language === "ar" ? fr : ar;
  return {
    question: primary.question || fallback.question || "",
    answer: primary.answer || fallback.answer || "",
  };
}

export async function searchFaqs(
  supabase: SupabaseClient,
  query: string,
  language: string,
): Promise<FaqHit[]> {
  // --- 1) Semantic search --------------------------------------------------
  try {
    const embedding = await getEmbedder().embed(query);
    const { data, error } = await supabase.rpc("match_chatbot_faqs", {
      query_embedding: embedding,
      match_threshold: 0.55,
      match_count: 4,
    });
    if (!error && data && data.length > 0) {
      return data.map((row: any) => ({
        category: row.category,
        ...pickLanguage(row, language),
        similarity: row.similarity,
      }));
    }
  } catch (e) {
    console.warn("FAQ vector search unavailable, using keyword fallback:", (e as Error).message);
  }

  // --- 2) Keyword fallback -------------------------------------------------
  const safe = query.replace(/[%_,()]/g, " ").trim();
  const words = safe.split(/\s+/).filter((w) => w.length > 2).slice(0, 4);
  const terms = words.length > 0 ? words : [safe];

  const orFilter = terms
    .map((w) =>
      `question_fr.ilike.%${w}%,question_ar.ilike.%${w}%,answer_fr.ilike.%${w}%,answer_ar.ilike.%${w}%`
    )
    .join(",");

  const { data, error } = await supabase
    .from("chatbot_faqs")
    .select("category, question_fr, question_ar, answer_fr, answer_ar")
    .eq("is_active", true)
    .or(orFilter)
    .limit(4);

  if (error) {
    console.error("FAQ keyword search failed:", error.message);
    return [];
  }
  return (data ?? []).map((row: any) => ({
    category: row.category,
    ...pickLanguage(row, language),
  }));
}
