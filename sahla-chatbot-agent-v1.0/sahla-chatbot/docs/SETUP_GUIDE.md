# 🚀 Setup Guide — Sahla Chatbot Agent

Complete deployment in ~30 minutes. You need:

- Your existing **Supabase project** (the one Sahla already uses)
- [Supabase CLI](https://supabase.com/docs/guides/cli) installed and logged in (`supabase login`) — *or* just the dashboard SQL editor for the SQL parts
- A **Gemini API key** (free): https://aistudio.google.com/apikey

---

## Step 1 — Run the database migrations

**Option A — Dashboard (easiest):** open *Supabase Dashboard → SQL Editor* and run these 3 files **in order**:

1. `supabase/migrations/001_chatbot_schema.sql`
2. `supabase/migrations/002_faq_knowledge_base.sql`
3. `supabase/migrations/003_seed_faqs.sql`

**Option B — CLI:** from the repo root, with your project linked (`supabase link --project-ref YOUR_REF`):

```bash
supabase db push
```

> ✅ Check: *Table Editor* now shows `chatbot_conversations`, `chatbot_messages`, `chatbot_faqs` (19 seeded FAQ rows).

---

## Step 2 — Map the adapter to YOUR tables (important!)

Open `supabase/functions/sahla-agent/adapters.ts` and edit `TABLE_MAP`:

```ts
products: {
  table: "products",       // ← your real products table name
  title: "title",          // ← your product name column
  price: "price",
  imageUrl: "image_url",   // ← your R2 image URL column
  status: "status",        // ← or null if you don't have one
  activeValue: "active",
  ...
},
orders: {
  table: "orders",
  userId: "user_id",       // ← the buyer column (references auth.users)
  status: "status",
  total: "total",          // ← e.g. "total_amount"
  ...
}
```

Set any column you don't have to `null`. This is the **only** file that touches your existing schema.

---

## Step 3 — Set the secrets

Copy `.env.example` to `.env`, fill it in, then:

```bash
supabase secrets set --env-file ./.env
```

Minimum required:

```bash
supabase secrets set GEMINI_API_KEY=AIza...
supabase secrets set EMBED_ADMIN_TOKEN=$(openssl rand -hex 24)
supabase secrets set SUPPORT_EMAIL=support@sahla-dz.online
supabase secrets set SUPPORT_PHONE=+213542834013
```

*(`SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY` are injected automatically — don't set them.)*

---

## Step 4 — Deploy the Edge Functions

```bash
supabase functions deploy sahla-agent
supabase functions deploy embed-faqs --no-verify-jwt
```

- `sahla-agent` keeps JWT verification ON → only logged-in app users can call it.
- `embed-faqs` is protected by your `EMBED_ADMIN_TOKEN` header instead.

---

## Step 5 — Generate the FAQ embeddings

One call fills the `embedding` column so semantic search works:

```bash
curl -X POST "https://YOUR-PROJECT-REF.supabase.co/functions/v1/embed-faqs" \
  -H "x-admin-token: YOUR_EMBED_ADMIN_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"all": true}'
# → {"total":19,"updated":19,"failed":0,...}
```

Re-run this after **every** FAQ edit. (Until you run it, the bot still works using keyword fallback search.)

---

## Step 6 — Test the backend

Edit the 3 variables at the top of `scripts/test_agent.sh`, then:

```bash
bash scripts/test_agent.sh "C'est quoi Sahla ?"
bash scripts/test_agent.sh "وين وصلت طلبيتي؟"
bash scripts/test_agent.sh "Je cherche un iphone"
```

You should see `event: status`, `event: delta` (the streamed answer) and `event: done`.

---

## Step 7 — Add the chat to your Flutter app

1. Copy `flutter/sahla_chatbot/` into your app repo, e.g. at `packages/sahla_chatbot/`.

2. In your app's `pubspec.yaml`:

```yaml
dependencies:
  sahla_chatbot:
    path: packages/sahla_chatbot
```

3. Open the chat from anywhere (e.g. a floating help button):

```dart
import 'package:sahla_chatbot/sahla_chatbot.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void openChatbot(BuildContext context) {
  Navigator.push(context, MaterialPageRoute(
    builder: (_) => SahlaChatScreen(
      config: SahlaChatConfig(
        supabase: Supabase.instance.client,
        supabaseUrl: 'https://YOUR-PROJECT-REF.supabase.co',
        supabaseAnonKey: 'YOUR_ANON_KEY',
        language: 'fr',                     // or 'ar' — follow the app locale
        primaryColor: const Color(0xFF00796B),  // your brand color
        accentColor: const Color(0xFFFF7A00),
        onProductTap: (productId) {
          // TODO: Navigator.push to your existing product details screen
        },
        onOrderTap: (orderId) {
          // TODO: navigate to your order details screen
        },
      ),
    ),
  ));
}
```

4. Follow the app language:

```dart
final lang = Localizations.localeOf(context).languageCode; // 'fr' | 'ar' | 'en'
```

> The user must be logged in (the module uses their Supabase session token). Show your login screen first for guests.

---

## Troubleshooting

| Symptom | Fix |
|---|---|
| `401 Invalid or expired session` | The app user isn't logged in, or you passed the anon key as the Bearer token. Use `session.accessToken`. |
| `GEMINI_API_KEY secret is not set` | Re-run Step 3, then **redeploy** the function. |
| `Product search failed: relation ... does not exist` | `TABLE_MAP` names don't match your schema (Step 2). |
| FAQ answers seem "keyword-ish" | Embeddings not generated — run Step 5. |
| `type "vector" does not exist` | Enable the `vector` extension: *Dashboard → Database → Extensions*, then re-run migration 002. |
| Streaming feels slow | Lower `streamDelayMs` to 0 in `config.ts` and redeploy. |

Logs: *Dashboard → Edge Functions → sahla-agent → Logs* (every tool error is logged there).
