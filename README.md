# LUMIO

Android-first social networking app built with Flutter.

## Product direction

LUMIO is a people-first social network with a Liquid Glass visual language. Phase 1 focuses on secure account access, real user profiles, profile editing, avatar uploads, and a reliable app foundation. Nearby discovery, stories, social feeds, and messaging are shipped only when connected to real backend data.

## Backend ownership

- **Supabase** is the source of truth for Auth, profiles, social data, media, and Realtime.
- **Firebase** is retained for Firebase Cloud Messaging (FCM) push delivery only.
- Do not duplicate social content or profile data in Firestore and Supabase.
- The Android app uses a Supabase publishable key only. Never put a Supabase secret/service-role key in the app or repository.

## Supabase project

Project URL: `https://ahartvfaxzqsxrhlkaio.supabase.co`

The existing schema migration is tracked in `supabase/migrations/0001_initial_schema.sql`. The repository documents profiles, posts, follows, likes, comments, chats, chat members, messages, device tokens, RLS, and media buckets. Live schema verification is currently pending a successful database inspection.

## Firebase setup (FCM only)

1. Keep the registered Firebase Android app configuration.
2. Enable Firebase Cloud Messaging.
3. Do not use Firebase Authentication, Firestore, or Firebase Storage for new social features.
4. Check Android notification permission and FCM configuration on a real device.
5. Push sending requires a trusted server-side sender. Never embed a service-account key in the APK.

## Flutter commands

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

## Phase 1 implementation notes

- Supabase email/password signup, login, and password reset remain the authentication source.
- Supabase profile creation/editing and avatar upload remain the profile source of truth.
- Firebase FCM device token registration remains optional and must not block sign-in.
- Guest/demo bypass has been removed from the authentication screen.
- The home feed now uses an honest empty state instead of sample posts and sample story accounts.
- A reusable, performance-conscious Liquid Glass surface has been added.
- The existing main branch is untouched; LUMIO work is isolated on `lumio/phase-1-foundation`.

## Not yet production-connected

Feed publishing, story persistence, reels, friend requests, nearby discovery, and full chat UI still require backend integration and real-device verification. They must not be presented as complete until end-to-end tests pass.
