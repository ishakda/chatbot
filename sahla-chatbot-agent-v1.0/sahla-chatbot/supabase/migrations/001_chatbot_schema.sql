-- ============================================================
-- Sahla Chatbot Agent — Migration 001: Core chat schema
-- ------------------------------------------------------------
-- Creates the conversation + message tables used by the chatbot,
-- with Row Level Security so users can only read their own chats.
-- All WRITES happen through the Edge Function (service role),
-- so regular users get read-only access.
-- ============================================================

create extension if not exists pgcrypto;

-- ------------------------------------------------------------
-- Conversations
-- ------------------------------------------------------------
create table if not exists public.chatbot_conversations (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references auth.users (id) on delete cascade,
  title       text not null default 'New conversation',
  language    text not null default 'fr',           -- fr | ar | en
  status      text not null default 'active'
              check (status in ('active', 'escalated', 'closed')),
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

create index if not exists chatbot_conversations_user_idx
  on public.chatbot_conversations (user_id, updated_at desc);

-- ------------------------------------------------------------
-- Messages
-- ------------------------------------------------------------
-- metadata jsonb can contain:
--   products  : [{id,title,price,currency,image_url,seller,rating}]  -> product cards
--   order     : {id,status,total,created_at}                          -> order status card
--   escalated : true                                                  -> escalation happened
--   support   : {email,phone}                                         -> support contact card
create table if not exists public.chatbot_messages (
  id              uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.chatbot_conversations (id) on delete cascade,
  user_id         uuid not null references auth.users (id) on delete cascade,
  role            text not null check (role in ('user', 'assistant')),
  content         text not null default '',
  metadata        jsonb not null default '{}'::jsonb,
  created_at      timestamptz not null default now()
);

create index if not exists chatbot_messages_conversation_idx
  on public.chatbot_messages (conversation_id, created_at asc);

create index if not exists chatbot_messages_user_idx
  on public.chatbot_messages (user_id, created_at desc);

-- ------------------------------------------------------------
-- Row Level Security
-- ------------------------------------------------------------
alter table public.chatbot_conversations enable row level security;
alter table public.chatbot_messages      enable row level security;

-- Users can READ their own conversations & messages.
-- (No insert/update/delete policies: the Edge Function writes
--  with the service role key, which bypasses RLS.)
drop policy if exists "Users read own conversations" on public.chatbot_conversations;
create policy "Users read own conversations"
  on public.chatbot_conversations
  for select
  to authenticated
  using (auth.uid() = user_id);

drop policy if exists "Users read own messages" on public.chatbot_messages;
create policy "Users read own messages"
  on public.chatbot_messages
  for select
  to authenticated
  using (auth.uid() = user_id);
