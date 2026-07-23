# 🎨 Customization Guide — Sahla Chatbot Agent

Everything you'll want to tweak, in one place.

---

## 1. Edit / add FAQs (the bot's knowledge)

The bot answers policy questions **only** from the `chatbot_faqs` table. To change what it knows:

**Update an answer** (SQL editor):

```sql
update public.chatbot_faqs
set answer_fr = 'La livraison prend de 1 à 3 jours à Alger et de 3 à 7 jours ailleurs.',
    answer_ar = 'يستغرق التوصيل من 1 إلى 3 أيام في الجزائر العاصمة ومن 3 إلى 7 أيام في باقي الولايات.'
where question_fr like '%délais de livraison%';
```

**Add a new FAQ:**

```sql
insert into public.chatbot_faqs (category, question_fr, question_ar, answer_fr, answer_ar)
values (
  'payment',
  'Acceptez-vous les cartes CIB et Edahabia ?',
  'هل تقبلون بطاقات CIB والذهبية؟',
  'Oui, le paiement par carte CIB/Edahabia est disponible sur certaines commandes…',
  'نعم، الدفع ببطاقة CIB أو الذهبية متوفر في بعض الطلبات…'
);
```

Categories: `delivery` · `payment` · `returns` · `account` · `seller` · `general` (you can invent new ones).

**⚠️ After every edit, regenerate embeddings:**

```bash
curl -X POST "https://YOUR-REF.supabase.co/functions/v1/embed-faqs" \
  -H "x-admin-token: YOUR_EMBED_ADMIN_TOKEN" -H "Content-Type: application/json" \
  -d '{"all": true}'
```

Deactivate an FAQ without deleting it: `update chatbot_faqs set is_active = false where id = '...';`

---

## 2. Change the bot's personality / rules

Edit `supabase/functions/sahla-agent/prompts.ts` — it's the bot's whole "brain tuning":

- Tone (more Darja? more formal?)
- Answer length limit
- Escalation policy
- What it should refuse

Then redeploy: `supabase functions deploy sahla-agent`.

Behaviour knobs in `config.ts`: `temperature`, `maxOutputTokens`, `maxAgentIterations`, `rateLimitPerMinute`, `streamChunkWords`, `streamDelayMs`.

---

## 3. Switch to a self-hosted open-source LLM (Ollama)

Zero code changes — env vars only. On a VPS with 8–16 GB RAM:

```bash
# on your server
curl -fsSL https://ollama.com/install.sh | sh
ollama pull qwen2.5:14b-instruct     # strong Arabic + French
ollama pull nomic-embed-text         # embeddings, 768 dims (matches the DB!)
# expose it over HTTPS, e.g. behind Caddy/Nginx with a domain
```

```bash
# then point the chatbot at it
supabase secrets set LLM_PROVIDER=openai
supabase secrets set OPENAI_BASE_URL=https://ai.your-domain.dz/v1
supabase secrets set OPENAI_API_KEY=ollama
supabase secrets set LLM_MODEL=qwen2.5:14b-instruct
supabase secrets set EMBEDDING_PROVIDER=openai
supabase secrets set EMBEDDING_MODEL=nomic-embed-text
supabase functions deploy sahla-agent && supabase functions deploy embed-faqs --no-verify-jwt
```

Re-run `embed-faqs` with `{"all": true}` after switching embedding models (old vectors aren't comparable).

Model suggestions (Arabic/Darja + French): `qwen2.5:14b-instruct` (best quality/RAM), `qwen2.5:7b-instruct` (small VPS), `llama3.1:8b`, `aya-expanse:8b` (multilingual specialist).

> Using **OpenAI** embeddings instead? `text-embedding-3-small` is 1536-dim — you must change the vector size:
> ```sql
> alter table chatbot_faqs alter column embedding type vector(1536);
> drop function if exists match_chatbot_faqs(vector, float, int);
> -- re-create match_chatbot_faqs from 002 replacing vector(768) with vector(1536)
> ```

---

## 4. Theme the Flutter chat

Everything visual is driven by `SahlaChatConfig`:

```dart
SahlaChatConfig(
  botName: 'Sahla',                        // header title
  primaryColor: const Color(0xFF00796B),   // header, bot accents
  accentColor: const Color(0xFFFF7A00),    // user bubbles, send button, prices
  language: 'ar',                          // full RTL UI
  ...
)
```

Deeper changes: `lib/src/ui/` (bubbles, cards) and `lib/src/l10n.dart` (all UI strings + starter chips — edit the Darja to your taste!).

---

## 5. Add a new tool (e.g. "track my seller sales")

Three edits in `supabase/functions/sahla-agent/`:

1. **`tools.ts`** — add a spec to `toolSpecs`:

```ts
{
  name: "get_my_sales",
  description: "For sellers: list the current user's recent sales.",
  parameters: { type: "object", properties: {} },
}
```

2. **`tools.ts`** — handle it in `executeTool`'s switch (query via a new adapter function; always filter by `ctx.userId`).

3. **`prompts.ts`** — tell the bot when to use it.

Redeploy. The model picks it up automatically.

---

## 6. Extension ideas (already prepared for)

- **Support tickets table**: in `tools.ts → escalate_to_support`, also `insert` into your own `support_tickets` table so your team has a queue.
- **OneSignal push on escalation**: call OneSignal's REST API in `escalate_to_support` to notify your support staff.
- **Guest mode**: relax the auth check in `index.ts` (keep the rate limit! key it on IP) — recommended only for FAQ-type questions.
- **Better product search**: swap the `ilike` in `adapters.ts` for Postgres full-text search or pgvector product embeddings — the tool interface stays the same.
- **WhatsApp channel**: the agent is a plain HTTP endpoint — a small webhook bridge (WhatsApp Cloud API → sahla-agent) reuses 100% of this code.
- **Chat history screen**: `SahlaChatService.loadConversations()` is ready — build a list screen and pass `conversationId` to `SahlaChatScreen` to resume.
