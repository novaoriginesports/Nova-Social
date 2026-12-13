# NOVA SOCIAL AI hybrid backend

## Service ownership

- **Supabase is the source of truth** for user authentication, profiles, posts, follows, likes, comments, direct messages, realtime subscriptions, and user media.
- **Firebase is used only for Firebase Cloud Messaging (FCM)** push delivery (and optional Crashlytics/Analytics later).
- Do not write the same social data to both Firebase and Supabase.
- Do not use Firebase Auth credentials or Firestore as the authorization layer for Supabase tables.

## Supabase setup

1. Create a Supabase project.
2. Open SQL Editor and run `supabase/migrations/0001_initial_schema.sql`.
3. In Project Settings > API, copy the Project URL and publishable/anon key.
4. Configure Flutter with compile-time defines:
   - `SUPABASE_URL`
   - `SUPABASE_ANON_KEY`
5. Never put a Supabase service_role key in the Android app or repository.

## Firebase setup

Keep the registered Firebase Android app and `google-services.json`. Firebase will be used for FCM only. Do not use Firebase Auth, Firestore, or Firebase Storage for new features.

## Migration status

This is the target architecture and initial Supabase schema. Existing Firebase Auth/Profile/Chat code remains in place until Supabase project credentials are supplied and the app is migrated and tested. Do not assume that adding the schema alone switches the running app to Supabase.
