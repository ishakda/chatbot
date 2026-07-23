# 🛍️ Sahla Chatbot Agent

**Open-source AI chatbot agent for the [Sahla](https://play.google.com/store/apps/details?id=com.northbridge.sahla) marketplace app** — built for the exact Sahla stack: **Flutter + Supabase** (works alongside OneSignal & Cloudflare R2). MIT licensed: the full code is yours.

The assistant speaks **Darja / Arabic, French and English**, and handles:

| Job | How |
|---|---|
| 🤝 Customer support & FAQs | Semantic search (RAG) over a bilingual FR/AR knowledge base — never invents policies |
| 📦 Order tracking | Reads the logged-in user's own orders (and only theirs) |
| 🔍 Product search & recommendations | Searches your catalog, shows tappable product cards in the chat |
| 🏪 Seller assistance | Onboarding, publishing listings, verification, selling tips |
| 👤 Human handoff | Escalates to your support team with a contact card when needed |

## Architecture

No new servers. Everything runs inside your existing Supabase project:

```
Flutter app (sahla_chatbot module)
   │  POST /functions/v1/sahla-agent   (SSE streaming)
   ▼
Supabase Edge Function  "sahla-agent"
   │  agent loop with tool calling
   ├── search_products      ──► your products table   (adapters.ts)
   ├── get_order_status     ──► your orders table     (adapters.ts)
   ├── search_faqs (RAG)    ──► chatbot_faqs + pgvector
   ├── escalate_to_support  ──► conversation status + contact card
   ▼
LLM provider (swappable via env var)
   ├── Google Gemini Flash   ← recommended default (free tier)
   └── Any OpenAI-compatible API — incl. self-hosted Ollama (100% open source)
```

Conversations & messages are stored in Supabase (`chatbot_conversations`, `chatbot_messages`) with **Row Level Security** — users can only read their own chats. All writes go through the Edge Function. The LLM API key never leaves the server.

## Repo structure

```
sahla-chatbot/
├── supabase/
│   ├── migrations/            ← 3 SQL files: schema, pgvector KB, seed FAQs (FR/AR)
│   └── functions/
│       ├── sahla-agent/       ← the agent (entrypoint: index.ts)
│       │   ├── adapters.ts    ← ⚠️ EDIT: map to YOUR products/orders tables
│       │   ├── prompts.ts     ← the bot's personality & rules
│       │   └── llm/           ← Gemini + OpenAI-compatible (Ollama) providers
│       └── embed-faqs/        ← generates FAQ embeddings
├── flutter/sahla_chatbot/     ← drop-in Flutter chat module
├── docs/
│   ├── SETUP_GUIDE.md         ← step-by-step deployment
│   └── CUSTOMIZATION.md       ← FAQs, prompts, Ollama, theming, new tools
├── scripts/test_agent.sh      ← curl test of the deployed agent
└── .env.example               ← all secrets documented
```

## Quick start (details in [docs/SETUP_GUIDE.md](docs/SETUP_GUIDE.md))

1. **Run the 3 migrations** in `supabase/migrations/` (SQL editor or CLI).
2. **Get a free Gemini API key** → https://aistudio.google.com/apikey
3. **Set secrets**: `supabase secrets set GEMINI_API_KEY=... EMBED_ADMIN_TOKEN=...`
4. **Edit `adapters.ts`** → put your real `products` / `orders` table & column names in `TABLE_MAP`.
5. **Deploy**: `supabase functions deploy sahla-agent` and `supabase functions deploy embed-faqs --no-verify-jwt`
6. **Generate FAQ embeddings** (one curl call — see setup guide).
7. **Add the Flutter module** (`packages/sahla_chatbot`) and open `SahlaChatScreen`.

## Choosing the AI engine

| Option | Quality (AR/FR) | Cost | Server needed |
|---|---|---|---|
| **Gemini Flash** (default) | ★★★★★ | Free tier, then ~pennies per 1000 chats | No |
| **Ollama self-hosted** (`qwen2.5:14b-instruct`) | ★★★★ | 0 DA per message | Yes (8–16 GB RAM VPS) |
| Any OpenAI-compatible API (OpenAI, Groq, Mistral…) | ★★★★★ | Pay per use | No |

Switch anytime with env vars only — see [docs/CUSTOMIZATION.md](docs/CUSTOMIZATION.md).

## ⚠️ Before going live — checklist

- [ ] **Edit the seed FAQ answers** (`003_seed_faqs.sql` or the `chatbot_faqs` table) to match Sahla's *real* policies (delivery times, fees, returns window, commissions). The shipped answers are sensible starters, not your legal policy.
- [ ] Map `TABLE_MAP` in `adapters.ts` to your real schema and test product search + order lookup.
- [ ] Set `SUPPORT_EMAIL` / `SUPPORT_PHONE` secrets (defaults: support@sahla-dz.online / +213542834013).
- [ ] Run `embed-faqs` after every FAQ edit.
- [ ] Test in all three languages, including Darja in Latin letters ("wach rak", "sahla kifach nbi3").

## Security model

- Users must be **logged in** (JWT verified server-side); guests get 401.
- **RLS**: users read only their own conversations/messages; order lookups are always filtered by the authenticated user id — the model can never query another user.
- Prompt-injection hardening: tool results and user text are treated as data; system prompt forbids revealing instructions or other users' data.
- Rate limit: 15 messages/user/minute (configurable in `config.ts`).

## License

[MIT](LICENSE) — free to use, modify and ship commercially.
