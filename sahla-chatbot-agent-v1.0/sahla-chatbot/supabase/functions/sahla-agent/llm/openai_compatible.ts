// ============================================================
// Sahla Chatbot Agent — OpenAI-compatible provider
// ------------------------------------------------------------
// Works with:
//   * OpenAI          (https://api.openai.com/v1)
//   * Ollama (SELF-HOSTED, 100% free & open source)
//       OPENAI_BASE_URL=http://YOUR-SERVER:11434/v1
//       LLM_MODEL=qwen2.5:14b-instruct   (good Arabic/French)
//       OPENAI_API_KEY=ollama            (any non-empty value)
//   * Groq, Together, Mistral, LM Studio, vLLM ... anything
//     that speaks the /chat/completions protocol.
// ============================================================

// deno-lint-ignore-file no-explicit-any
import { CONFIG } from "../config.ts";
import type { AgentMessage, LLMProvider, LLMResult, ToolCall, ToolSpec } from "./provider.ts";

export class OpenAICompatibleProvider implements LLMProvider {
  private headers(): Record<string, string> {
    const h: Record<string, string> = { "Content-Type": "application/json" };
    if (CONFIG.openaiApiKey) h["Authorization"] = `Bearer ${CONFIG.openaiApiKey}`;
    return h;
  }

  async chat(system: string, messages: AgentMessage[], tools: ToolSpec[]): Promise<LLMResult> {
    const oaMessages: any[] = [{ role: "system", content: system }];
    for (const m of messages) {
      if (m.role === "assistant" && m.toolCalls && m.toolCalls.length > 0) {
        oaMessages.push({
          role: "assistant",
          content: m.content || null,
          tool_calls: m.toolCalls.map((tc) => ({
            id: tc.id,
            type: "function",
            function: { name: tc.name, arguments: JSON.stringify(tc.args) },
          })),
        });
      } else if (m.role === "tool") {
        oaMessages.push({
          role: "tool",
          tool_call_id: m.toolCallId ?? "call_1",
          content: m.content,
        });
      } else {
        oaMessages.push({ role: m.role, content: m.content });
      }
    }

    const body: Record<string, unknown> = {
      model: CONFIG.llmModel,
      messages: oaMessages,
      temperature: CONFIG.temperature,
      max_tokens: CONFIG.maxOutputTokens,
    };
    if (tools.length > 0) {
      body.tools = tools.map((t) => ({
        type: "function",
        function: { name: t.name, description: t.description, parameters: t.parameters },
      }));
    }

    const res = await fetch(`${CONFIG.openaiBaseUrl}/chat/completions`, {
      method: "POST",
      headers: this.headers(),
      body: JSON.stringify(body),
    });
    if (!res.ok) {
      const errText = await res.text();
      throw new Error(`LLM API error ${res.status}: ${errText.slice(0, 500)}`);
    }

    const data = await res.json();
    const msg = data?.choices?.[0]?.message ?? {};
    const toolCalls: ToolCall[] = (msg.tool_calls ?? []).map((tc: any, i: number) => {
      let args: Record<string, unknown> = {};
      try {
        args = JSON.parse(tc.function?.arguments ?? "{}");
      } catch { /* keep empty args */ }
      return { id: tc.id ?? `call_${i + 1}`, name: tc.function?.name ?? "", args };
    });

    return { text: (msg.content ?? "").trim(), toolCalls };
  }

  async embed(text: string): Promise<number[]> {
    const res = await fetch(`${CONFIG.openaiBaseUrl}/embeddings`, {
      method: "POST",
      headers: this.headers(),
      body: JSON.stringify({
        model: CONFIG.embeddingModel || "nomic-embed-text",
        input: text.slice(0, 8000),
      }),
    });
    if (!res.ok) {
      const errText = await res.text();
      throw new Error(`Embedding API error ${res.status}: ${errText.slice(0, 300)}`);
    }
    const data = await res.json();
    const values: number[] = data?.data?.[0]?.embedding ?? [];
    if (values.length === 0) throw new Error("Embedding API returned an empty embedding.");
    return values;
  }
}
