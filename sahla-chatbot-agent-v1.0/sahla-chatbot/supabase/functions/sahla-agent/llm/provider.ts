// ============================================================
// Sahla Chatbot Agent — LLM provider abstraction
// ------------------------------------------------------------
// One tiny interface, two implementations:
//   * gemini.ts             -> Google Gemini (recommended default)
//   * openai_compatible.ts  -> any OpenAI-compatible API
//                              (OpenAI, Groq, Together, Mistral,
//                               and self-hosted Ollama!)
// Switch with the LLM_PROVIDER env var — no code changes.
// ============================================================

import { CONFIG } from "../config.ts";
import { GeminiProvider } from "./gemini.ts";
import { OpenAICompatibleProvider } from "./openai_compatible.ts";

export type Role = "user" | "assistant" | "tool";

export interface ToolCall {
  id: string;
  name: string;
  args: Record<string, unknown>;
}

export interface AgentMessage {
  role: Role;
  content: string;
  /** Present on assistant messages that requested tool calls. */
  toolCalls?: ToolCall[];
  /** Present on tool result messages. */
  toolCallId?: string;
  name?: string;
}

/** JSON-schema style tool description (OpenAPI subset — works for both providers). */
export interface ToolSpec {
  name: string;
  description: string;
  parameters: Record<string, unknown>;
}

export interface LLMResult {
  text: string;
  toolCalls: ToolCall[];
}

export interface LLMProvider {
  /** One chat completion. `system` is passed separately from history. */
  chat(system: string, messages: AgentMessage[], tools: ToolSpec[]): Promise<LLMResult>;
  /** Text embedding for FAQ semantic search (768 dims expected). */
  embed(text: string): Promise<number[]>;
}

let cached: LLMProvider | null = null;

export function getProvider(): LLMProvider {
  if (cached) return cached;
  cached = CONFIG.llmProvider === "openai"
    ? new OpenAICompatibleProvider()
    : new GeminiProvider();
  return cached;
}

/** Embeddings may use a different provider than chat (EMBEDDING_PROVIDER). */
export function getEmbedder(): LLMProvider {
  if (CONFIG.embeddingProvider === CONFIG.llmProvider) return getProvider();
  return CONFIG.embeddingProvider === "openai"
    ? new OpenAICompatibleProvider()
    : new GeminiProvider();
}
