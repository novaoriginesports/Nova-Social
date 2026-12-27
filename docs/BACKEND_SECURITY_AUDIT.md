# NOVA Social — Backend and Security Audit

Date: 2026-12-27
Branch: `platform/github-foundation`
Supabase project: `ahartvfaxzqsxrhlkaio`

## Scope and safety

This was a read-only inspection of the live Supabase project and the Flutter source on the working GitHub branch. No database schema, policies, auth settings, storage settings, or user data were changed.

## Live database inventory

- 17 tables in the `public` schema; RLS is enabled on all 17.
- Live migration history contains 6 entries:
  - `20261213160614_nova_social_core_schema`
  - `20261213181643_enable_realtime_messages`
  - `20261214023235_chat_activity_and_media_storage`
  - `20261214023540_private_post_media_paths`
  - `20261214023822_nova_discovery_rpc`
  - `20261214024104_nova_search_people`
- Repository currently contains only `0001_initial_schema.sql` and `0002_post_media_path.sql`.
- Treat the migration history as unreconciled. Do not apply, reset, or recreate migrations until the six live versions are represented and compared with the repository.

## Confirmed application/backend mismatches

### 1. Chat image upload path conflicts with Storage policy

Flutter `lib/services/chat_service.dart` uploads chat images to:

`chats/<chat_id>/<user_id>-<timestamp>.jpg`

The live `nova-posts` Storage INSERT policy requires the first folder segment to equal the authenticated user's UUID. For the path above, the first segment is `chats`, not the user's UUID. This means the upload is expected to be rejected by the current policy.

The service also stores a time-limited signed URL (7 days) in `messages.media_url`, rather than a durable object path. A message opened after URL expiry may no longer display its image.

Recommended design: store chat media in a dedicated private bucket, use a path beginning with the authenticated user UUID (or a carefully designed chat-scoped policy), persist the object path, and create a fresh signed URL when rendering. Test with two accounts before release.

### 2. Chat creation does not reuse existing direct conversations

`ChatService.openChat()` inserts a new chat and two membership rows each time. No lookup/reuse or uniqueness protection for a direct conversation was found in this method. Repeatedly opening the same person's chat can create duplicate threads.

Recommended design: define a canonical pair identity for one-to-one chats and enforce uniqueness in the database, then make chat creation idempotent. This needs a reviewed schema migration and concurrency tests.

### 3. Stories backend exists, app service is not connected

Live schema includes `stories`, `story_views`, and `story_reactions`, and a private `nova-stories` bucket. The inspected Flutter services do not provide story create/list/view/react operations. The main UI contains story-related presentation, but a complete persisted story flow is not established.

### 4. Private media policy needs clarification

The `nova-posts` bucket is configured as private, but the live Storage policies include a SELECT policy for both `anon` and `authenticated` on that bucket. Verify intended visibility with unauthenticated and authenticated download tests. Do not assume the bucket's private flag alone describes the effective policy.

## Security and performance findings

Supabase project checks reported:

- `public.rls_auto_enable()` is SECURITY DEFINER and executable by `anon` and `authenticated`. It is an event-trigger function; still, its exposed-schema grants should be reviewed and restricted to the minimum required.
- `public.is_chat_member(uuid, uuid)` is SECURITY DEFINER and executable by authenticated users. Its current body compares the supplied user ID with `auth.uid()`, which limits the membership lookup to the caller. Keep that guard if the function remains callable; consider moving internal helpers out of the exposed schema in a reviewed change.
- Leaked-password protection is disabled in Supabase Auth.
- Nine RLS policy performance warnings were reported for story-related policies using per-row auth function evaluation.
- A multiple-permissive-policy warning was also reported; review exact policy overlap before consolidation.

Do not make broad policy edits based only on linter warnings. Preserve intended access semantics and test as two separate users, including non-members attempting to read chats, messages, media, and story data.

## Recommended implementation order

1. Reconcile all six live migration versions with source control.
2. Fix chat media path and persist object paths, with two-account Storage tests.
3. Make direct chat creation idempotent with a database uniqueness guarantee.
4. Review public/private media access and SECURITY DEFINER grants.
5. Enable leaked-password protection after checking auth UX and project settings.
6. Optimize story RLS policies without changing their authorization behavior.
7. Implement story service and connect UI only after the backend access model is verified.

## Verification status

- Live table inventory and migration history read successfully.
- Storage bucket configuration and Storage RLS policies read successfully.
- Chat/story RLS policies and SECURITY DEFINER function definitions read successfully.
- No production database or project settings were modified.
- No end-to-end device test was run; the identified chat upload failure is a policy/path mismatch derived from the current source and live policy definitions and should be confirmed with a controlled test account before release.
