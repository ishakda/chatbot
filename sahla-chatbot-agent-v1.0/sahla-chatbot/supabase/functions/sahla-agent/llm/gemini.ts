// ============================================================
// Sahla Chatbot Agent — Google Gemini provider (REST v1beta)
// Recommended default: excellent Arabic/Darja + French,
// generous free tier, very cheap at scale.
// Get a free API key: https://aistudio.google.com/apikey
// ============================================================

// deno-lint-ignore-file no-explicit-any
import { CONFIG } from "../config.ts";
import type { AgentMessage, LLMProvider, LLMResult, ToolCall, ToolSpec } from "./provider.ts";

const BASE = "https://generativelanguage.googleapis.com/v1beta";

export class GeminiProvider implements LLMProvider {
  async chat(system: string, messages: AgentMessage[], tools: ToolSpec[]): Promise<LLMResult> {
    const contents = messages.map(toGeminiContent);

    const body: Record<string, unknown> = {
      systemInstruction: { parts: [{ text: system }] },
      contents,
      generationConfig: {
        temperature: CONFIG.temperature,
        maxOutputTokens: CONFIG.maxOutputTokens,
      },
    };
    if (tools.length > 0) {
      body.tools = [{
        functionDeclarations: tools.map((t) => ({
          name: t.name,
          description: t.description,
          parameters: t.parameters,
        })),
      }];
    }

    const res = await fetch(
      `${BASE}/models/${CONFIG.llmModel}:generateContent?key=${CONFIG.geminiApiKey}`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(body),
      },
    );
    if (!res.ok) {
      const errText = await res.text();
      throw new Error(`Gemini API error ${res.status}: ${errText.slice(0, 500)}`);
    }

    const data = await res.json();
    const parts: any[] = data?.candidates?.[0]?.content?.parts ?? [];

    let text = "";
    const toolCalls: ToolCall[] = [];
    for (const part of parts) {
      if (typeof part.text === "string") text += part.text;
      if (part.functionCall) {
        toolCalls.push({
          id: `call_${toolCalls.length + 1}`,
          name: part.functionCall.name,
          args: (part.functionCall.args ?? {}) as Record<string, unknown>,
        });
      }
    }
    return { text: text.trim(), toolCalls };
  }

  async embed(text: string): Promise<number[]> {
    const model = CONFIG.embeddingModel || "text-embedding-004";
    const res = await fetch(
      `${BASE}/models/${model}:embedContent?key=${CONFIG.geminiApiKey}`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ content: { parts: [{ text: text.slice(0, 8000) }] } }),
      },
    );
    if (!res.ok) {
      const errText = await res.text();
      throw new Error(`Gemini embedding error ${res.status}: ${errText.slice(0, 300)}`);
    }
    const data = await res.json();
    const values: number[] = data?.embedding?.values ?? [];
    if (values.length === 0) throw new Error("Gemini returned an empty embedding.");
    return values;
  }
}

// ------------------------------------------------------------
// Convert our neutral message format to Gemini "contents"
// ------------------------------------------------------------
function toGeminiContent(m: AgentMessage): Record<string, unknown> {
  if (m.role === "assistant") {
    const parts: any[] = [];
    if (m.content) parts.push({ text: m.content });
    for (const tc of m.toolCalls ?? []) {
      parts.push({ functionCall: { name: tc.name, args: tc.args } });
    }
    if (parts.length === 0) parts.push({ text: "" });
    return { role: "model", parts };
  }
  if (m.role === "tool") {
    let parsed: unknown;
    try {
      parsed = JSON.parse(m.content);
    } catch {
      parsed = m.content;
    }
    return {
      role: "user",
      parts: [{
        functionResponse: {
          name: m.name ?? "tool",
          response: { output: parsed },
        },
      }],
    };
  }
  // user
  return { role: "user", parts: [{ text: m.content }] };
}
