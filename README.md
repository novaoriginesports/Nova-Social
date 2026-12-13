# NOVA SOCIAL

Flutter social app project.

## Firebase backend setup

The repository now includes starter Firestore and Storage security rules. These files do **not** create or connect a Firebase project automatically.

1. Create a Firebase project at https://console.firebase.google.com/.
2. Add an Android app using the exact Android application ID from this repository's `android/app/build.gradle` or `android/app/build.gradle.kts`.
3. Install the Firebase CLI and FlutterFire CLI on a computer.
4. From the Flutter project root, run:

   ```bash
   firebase login
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```

5. Enable Email/Password under Firebase Authentication > Sign-in method.
6. Deploy the included rules:

   ```bash
   firebase deploy --only firestore:rules,storage
   ```

7. Add the Firebase Flutter packages and initialize Firebase using the generated `firebase_options.dart` before enabling live sign-in, database reads/writes, or uploads.

## Current implementation status

The current feed, likes, comments, profile edits, and post composer are local preview functionality. They are not yet synchronized to Firebase. Do not put service-account private keys or other secrets in this repository.
