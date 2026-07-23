-- ============================================================
-- Sahla Chatbot Agent — Migration 002: FAQ knowledge base (RAG)
-- ------------------------------------------------------------
-- Bilingual (FR/AR) FAQ table with pgvector semantic search.
-- The chatbot answers policy questions (delivery, payment,
-- returns, selling...) from THIS table — never from imagination.
--
-- Embedding dimension = 768:
--   * Gemini  text-embedding-004  -> 768 dims (default)
--   * Ollama  nomic-embed-text    -> 768 dims (self-hosted option)
-- If you switch to OpenAI text-embedding-3-small (1536 dims),
-- see docs/CUSTOMIZATION.md.
-- ============================================================

create extension if not exists vector with schema extensions;

create table if not exists public.chatbot_faqs (
  id          uuid primary key default gen_random_uuid(),
  category    text not null,                 -- delivery | payment | returns | account | seller | general
  question_fr text,
  question_ar text,
  answer_fr   text,
  answer_ar   text,
  embedding   vector(768),                   -- filled by the `embed-faqs` Edge Function
  is_active   boolean not null default true,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

create index if not exists chatbot_faqs_category_idx
  on public.chatbot_faqs (category)
  where is_active;

-- With a small FAQ set (< 1000 rows) a sequential scan is fast.
-- When your knowledge base grows, uncomment this HNSW index:
-- create index chatbot_faqs_embedding_idx
--   on public.chatbot_faqs
--   using hnsw (embedding vector_cosine_ops);

-- ------------------------------------------------------------
-- Semantic search function (called by the agent via RPC)
-- ------------------------------------------------------------
create or replace function public.match_chatbot_faqs (
  query_embedding vector(768),
  match_threshold float default 0.55,
  match_count     int   default 4
)
returns table (
  id          uuid,
  category    text,
  question_fr text,
  question_ar text,
  answer_fr   text,
  answer_ar   text,
  similarity  float
)
language sql
stable
set search_path = public, extensions
as $$
  select
    f.id,
    f.category,
    f.question_fr,
    f.question_ar,
    f.answer_fr,
    f.answer_ar,
    1 - (f.embedding <=> query_embedding) as similarity
  from public.chatbot_faqs f
  where f.is_active
    and f.embedding is not null
    and 1 - (f.embedding <=> query_embedding) > match_threshold
  order by f.embedding <=> query_embedding
  limit match_count;
$$;

-- ------------------------------------------------------------
-- Row Level Security
-- ------------------------------------------------------------
alter table public.chatbot_faqs enable row level security;

-- Logged-in users may read active FAQs (useful if you later add
-- an in-app Help Center screen). Writes: service role only.
drop policy if exists "Authenticated read active faqs" on public.chatbot_faqs;
create policy "Authenticated read active faqs"
  on public.chatbot_faqs
  for select
  to authenticated
  using (is_active);
