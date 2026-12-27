# Chat Inbox Edge Function

Status: implementation added to the GitHub working branch; not deployed.

## Endpoint
`POST /functions/v1/chat-inbox?offset=0&limit=30`

The caller must send its current Supabase access token:
`Authorization: Bearer <access_token>`

No user ID is accepted in the request body. The function verifies the token with Supabase Auth, derives the user ID from the verified identity, and scopes every elevated query to that identity's memberships.

## Pagination
- `offset` defaults to 0 and must be a non-negative integer.
- `limit` defaults to 30 and is capped at 50.
- The function fetches one extra membership row to determine whether another page exists.
- Response includes `next_offset` and `has_more`.
- Membership pages are ordered by `chat_id` for deterministic offset pagination. Conversation rows within each page are sorted by latest message time.
- Latest message previews are fetched per chat, avoiding a single global 500-message limit that could omit previews for older conversations.

## Response
Returns `conversations` with chat ID, other participant ID, limited public profile fields, and latest message preview/timestamp. Empty conversations are included with null latest-message fields.

The current response selects one other participant per chat. Group-chat participant presentation needs a separate UI/API pass before group chats are considered fully supported.

## Required Edge Function secrets
- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`
- `SUPABASE_SERVICE_ROLE_KEY`

The service-role key must remain in Supabase Edge Function secrets. Never add it to Flutter, GitHub source, build arguments, or app configuration.

## Direct-chat duplication
Flutter now checks whether the two users already share a chat before creating a new one. This is a best-effort client check, not race-safe. A unique database constraint and trusted server-side RPC/Edge Function are still required to guarantee one direct chat when both users start a conversation simultaneously. The SQL proposal in `docs/proposals/direct-chat-idempotency.sql` has not been deployed.

## Deployment and verification
1. Review this function and configure the three secrets in the Supabase project.
2. Deploy only after an authorized project owner approves deployment.
3. Test with two accounts: a member sees only their own chats; a non-member cannot retrieve a chat; empty chats return null latest-message fields.
4. Test offset pages for no duplicates or omissions while the membership set is stable.
5. Verify profile fields remain limited to username, display_name, and avatar_url.

This code has not been deployed or runtime-tested. The live database has not been changed.
