# Platform Foundation & Verified Audit

## Scope

This document records the initial read-only audit and the safe implementation sequence for the existing social application. It does not authorize destructive changes to application code, Supabase data, storage, authentication, or the main branch.

## Repository baseline

- Repository: `novaoriginesports/Nova-Social`
- Source branch: `lumio/phase-1-foundation`
- Working branch: `platform/github-foundation`
- Default branch: `main` (must remain untouched during this work)
- Current Flutter package name: `lumio`
- Current product description: Android-first social networking app
- Existing Flutter dependencies include Supabase Flutter, Firebase Core/Messaging, image picker, and video player.
- Existing code includes authentication, profile, social content, chat, FCM, and Liquid Glass UI files.

## Backend baseline (read-only inspection)

- Supabase project ref: `ahartvfaxzqsxrhlkaio`
- 17 public tables were returned by the schema inspection.
- RLS is enabled on all 17 returned tables.
- The live database reports 6 migrations.
- The repository currently contains migration files `0001_initial_schema.sql` and `0002_post_media_path.sql`.
- Existing records were observed in profiles and device_tokens. Other inspected social-content tables were empty at audit time.
- Firebase is documented as push delivery (FCM) only; Supabase remains the source of truth for social data.

## Items requiring review before production

- Reconcile repository migration files with the six migrations reported by the live project. Do not replay or reset migrations as part of this review.
- Review database advisor warnings for SECURITY DEFINER function execution permissions and RLS query performance.
- Leaked-password protection was reported disabled; assess and enable it through the supported Supabase Auth configuration after reviewing sign-in impact.
- Verify storage bucket policies, auth redirect URLs, and production secrets handling before public launch.
- Do not place Supabase service-role/secret keys or Firebase service-account credentials in the Flutter app or Git repository.

## Delivery sequence

1. Preserve baseline and document current repository/backend state.
2. Verify CI/build configuration and existing app behavior.
3. Review schema, RLS policies, functions, and storage policies without modifying production data.
4. Stabilize authentication, profile editing, and avatar upload end-to-end.
5. Implement real feed publishing and media upload.
6. Implement stories, reels/video processing, and discovery.
7. Implement messaging, read states, reactions, and push notifications.
8. Build responsive web client and shared API contracts.
9. Add admin, creator, business, developer, and support portals in stages.
10. Run security, performance, accessibility, and release checks before deployment.

## Change-control rules

- Work only on `platform/github-foundation` or subsequent feature branches.
- Keep `main` untouched.
- Do not delete or rename existing app features until their usage and dependencies are mapped.
- Do not reset, truncate, or reseed the connected Supabase project.
- Add database changes only as reviewed, forward-only migrations with rollback notes.
- Never claim a feature is complete until the real backend flow and tests pass.
- Record each implementation step and its verification result in this document or a linked issue.

## Initial audit limitations

This is a metadata and repository-file audit, not a full penetration test, complete policy review, or device build. Android compilation, end-to-end behavior, and every RLS policy still require dedicated verification.
