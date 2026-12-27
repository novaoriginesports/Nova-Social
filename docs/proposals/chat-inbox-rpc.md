# Chat inbox integration: required backend contract

Status: design proposal only. No production database changes have been made.

## Why the Flutter inbox cannot safely list real conversations yet

The live RLS policies currently allow an authenticated user to read only their own
rows from `chat_members`. That is a good privacy boundary, but it means the client
cannot discover the other participant's user ID for each conversation. The
`chats` table is readable by members, and `messages` are readable by chat
members, but neither gives the inbox a reliable participant identity for a chat
with no messages.

Do not weaken `chat_members` SELECT to expose every participant row just to make
the inbox work. That would expose relationship metadata more broadly than needed.

## Required API response

Add a server-controlled inbox endpoint (prefer a Supabase Edge Function that
validates the caller's JWT) returning only conversations for the authenticated
user. Each item should contain:

- `chat_id`
- `other_user_id`
- `display_name` and `username`
- `avatar_url`
- `last_message_body` and `last_message_type` (nullable)
- `last_message_at` (nullable)

The server must derive the caller identity from the verified JWT. It must not
accept a caller-supplied owner/user ID as authority. It must verify membership
before returning any conversation, and return only the other participant's
approved public profile fields.

## Direct-chat creation

The current client-side `openChat()` inserts a new chat on every call. It can
create duplicate direct conversations. The existing SQL proposal
`docs/proposals/direct-chat-idempotency.sql` is not deployed and must be
reviewed alongside this inbox contract before implementation.

## Client integration sequence

1. Implement and test the authenticated inbox endpoint.
2. Add a typed Dart model for inbox items.
3. Replace the demo-only `_ChatsPage` list with real inbox data and explicit
   loading, empty, and error states.
4. Open a thread using the returned `chat_id` and `other_user_id`.
5. Integrate message stream, read receipts, typing, presence, and signed media
   URLs into the thread UI.
6. Verify with two real test accounts, including a conversation with no messages.
7. Run Android CI and fix compile/test failures before merging to `main`.

## Safety / deployment constraints

- Do not add a broad SELECT policy to `chat_members` for convenience.
- Do not put a service-role key in Flutter.
- Do not deploy a SECURITY DEFINER function in an exposed schema without a
  dedicated security review.
- Reconcile repository migrations with the existing live migration history
  before applying schema changes.
- This document is a proposal; it does not authorize or perform production
  changes.
