# Chat Inbox Edge Function

Status: implementation added to the GitHub working branch; not deployed.

## Endpoint
`POST /functions/v1/chat-inbox`

The caller must send its current Supabase access token:
`Authorization: Bearer <access_token>`

No user ID is accepted in the request body. The function verifies the token with Supabase Auth, derives the user ID from the verified identity, then uses a server-only service-role client to query only that user's chat memberships and the corresponding other participants.

## Response
Returns `{ "conversations": [...] }` with chat ID, other participant ID, public profile fields, and latest message preview/timestamp. The response is sorted newest-first. It includes conversations with no messages.

## Required Edge Function secrets
- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`
- `SUPABASE_SERVICE_ROLE_KEY`

The service-role key must remain in Supabase Edge Function secrets. Never add it to Flutter, GitHub source, build arguments, or app configuration.

## Deployment and verification
1. Review this function and configure the three secrets in the Supabase project.
2. Deploy only after an authorized project owner approves deployment.
3. Test with two accounts: a member sees their own conversation; a non-member cannot retrieve it; an empty conversation is returned with null latest-message fields.
4. Verify profile fields are limited to username, display_name, and avatar_url.

This code has not been deployed or runtime-tested. The live database has not been changed.
