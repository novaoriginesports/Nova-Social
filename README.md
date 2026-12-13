# NOVA SOCIAL AI

Flutter social app with a hybrid backend.

## Backend ownership

- **Supabase** is the source of truth for app accounts (Auth), profiles, social data (PostgreSQL), user media (Storage), and Realtime.
- **Firebase** is retained for Firebase Cloud Messaging (FCM) push delivery only.
- Do not duplicate social content or profile data in Firestore and Supabase.
- The Flutter app initializes Supabase with the project URL and publishable key. A publishable key is intended for client apps; never put a Supabase secret/service-role key in the app or repository.

## Supabase project

Project URL: `https://ahartvfaxzqsxrhlkaio.supabase.co`

The initial social schema is tracked in `supabase/migrations/0001_initial_schema.sql`. The live Supabase project currently has migration `nova_social_core_schema` applied. It includes profiles, posts, follows, likes, comments, chats, chat members, messages, device tokens, RLS, and media buckets.

## Firebase setup (FCM only)

1. Keep the Firebase Android app and `android/app/google-services.json`.
2. Enable Firebase Cloud Messaging for the Firebase project.
3. Do not enable/use Firebase Authentication, Firestore, or Firebase Storage for new NOVA app features.
4. Android notification permission and Firebase project configuration must be checked on a real device before expecting push notifications.
5. FCM token registration is stored in Supabase `device_tokens`. Actual push sending requires a trusted server-side sender (for example a Firebase Admin SDK function); never send using a service-account key embedded in the APK.

## Flutter configuration

Dependencies are declared in `pubspec.yaml`. Run:

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

The Supabase project URL and publishable key currently appear in `lib/main.dart`; these are client-side values, not secret credentials. Rotate any secret keys if they were ever committed.

## Current feature status

- Supabase email/password signup, login, and password-reset flow is wired in `lib/screens/auth_screen.dart`.
- Supabase profile creation/editing and avatar uploads are wired in `lib/services/user_profile_service.dart`.
- Firebase FCM device-token registration is wired in `lib/services/fcm_service.dart` and stores tokens in Supabase.
- Feed posts, likes, comments, Stories, Reels, and direct messaging UI still contain local preview/demo behavior until their app screens are connected to the Supabase tables.
- Push token registration is implemented; server-side push dispatch and notification event triggers are not implemented yet.
- Run Flutter build and real-device tests before distributing an APK.
