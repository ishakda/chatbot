// ============================================================
// Sahla Chatbot Agent — The agent loop
// ------------------------------------------------------------
// Classic tool-calling loop:
//   1. Send history + tools to the LLM.
//   2. If it requests tool calls -> execute them, feed results
//      back, and loop (max CONFIG.maxAgentIterations rounds).
//   3. When it answers with plain text -> that's the reply.
// ============================================================

import { CONFIG } from "./config.ts";
import { buildSystemPrompt, FALLBACK_ANSWER } from "./prompts.ts";
import { type AgentMessage, getProvider } from "./llm/provider.ts";
import { type AgentContext, executeTool, toolSpecs } from "./tools.ts";

export interface AgentRunResult {
  text: string;
}

/**
 * Runs the agent for one user message.
 * @param onToolStatus called before each tool execution — used to
 *        stream "Searching products..." status events to the app.
 */
export async function runAgent(
  ctx: AgentContext,
  history: AgentMessage[],
  onToolStatus?: (toolName: string) => void | Promise<void>,
): Promise<AgentRunResult> {
  const provider = getProvider();
  const system = buildSystemPrompt(ctx.language);
  const messages: AgentMessage[] = [...history];

  for (let i = 0; i < CONFIG.maxAgentIterations; i++) {
    const isLastRound = i === CONFIG.maxAgentIterations - 1;
    // On the last allowed round, remove tools to force a final answer.
    const result = await provider.chat(system, messages, isLastRound ? [] : toolSpecs);

    if (result.toolCalls.length === 0 || isLastRound) {
      const text = result.text.trim();
      return { text: text.length > 0 ? text : fallback(ctx.language) };
    }

    // The model asked for tools — record its request, then execute.
    messages.push({
      role: "assistant",
      content: result.text ?? "",
      toolCalls: result.toolCalls,
    });

    for (const call of result.toolCalls) {
      if (onToolStatus) await onToolStatus(call.name);
      const output = await executeTool(call.name, call.args, ctx);
      messages.push({
        role: "tool",
        toolCallId: call.id,
        name: call.name,
        content: output,
      });
    }
  }

  return { text: fallback(ctx.language) };
}

function fallback(language: string): string {
  return FALLBACK_ANSWER[language] ?? FALLBACK_ANSWER.fr;
}
