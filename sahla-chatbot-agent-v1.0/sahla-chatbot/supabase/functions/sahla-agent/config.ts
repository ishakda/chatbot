// ============================================================
// Sahla Chatbot Agent — Configuration
// All values come from Edge Function secrets (env vars).
// See .env.example at the repo root for documentation.
// ============================================================

export const CONFIG = {
  // --- LLM ---------------------------------------------------
  llmProvider: (Deno.env.get("LLM_PROVIDER") ?? "gemini") as "gemini" | "openai",
  llmModel: Deno.env.get("LLM_MODEL") ?? "gemini-2.5-flash",
  geminiApiKey: Deno.env.get("GEMINI_API_KEY") ?? "",
  openaiBaseUrl: (Deno.env.get("OPENAI_BASE_URL") ?? "https://api.openai.com/v1").replace(/\/$/, ""),
  openaiApiKey: Deno.env.get("OPENAI_API_KEY") ?? "",

  // --- Embeddings (FAQ semantic search) ----------------------
  embeddingProvider: (Deno.env.get("EMBEDDING_PROVIDER") ??
    Deno.env.get("LLM_PROVIDER") ?? "gemini") as "gemini" | "openai",
  embeddingModel: Deno.env.get("EMBEDDING_MODEL") ?? "text-embedding-004",

  // --- Support contact (shown on escalation) -----------------
  supportEmail: Deno.env.get("SUPPORT_EMAIL") ?? "support@sahla-dz.online",
  supportPhone: Deno.env.get("SUPPORT_PHONE") ?? "+213542834013",

  // --- Agent behaviour ---------------------------------------
  maxAgentIterations: 5,     // max tool-calling rounds per message
  maxHistoryMessages: 20,    // conversation context window (messages)
  maxMessageLength: 2000,    // reject longer user messages
  rateLimitPerMinute: 15,    // max user messages per minute
  temperature: 0.4,
  maxOutputTokens: 1024,
  streamChunkWords: 6,       // words per SSE delta (typewriter effect)
  streamDelayMs: 25,         // delay between deltas (0 = as fast as possible)
};

export function assertConfig(): string | null {
  if (CONFIG.llmProvider === "gemini" && !CONFIG.geminiApiKey) {
    return "GEMINI_API_KEY secret is not set.";
  }
  if (CONFIG.llmProvider === "openai" && !CONFIG.openaiBaseUrl) {
    return "OPENAI_BASE_URL secret is not set.";
  }
  return null;
}
