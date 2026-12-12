# Classora

**Connect. Teach. Learn. Anywhere.**

Classora is an early-stage cross-platform classroom foundation for mobile and web. The current source includes:

- Flutter Android and Web application shell.
- Supabase phone OTP sign-in integration (requires a configured Supabase project and SMS provider).
- Initial classroom, profile, chat placeholder, and local whiteboard UI.
- PDF file selection (the current screen does not yet render PDF pages or upload files).
- Initial Supabase schema and row-level security policies for profiles, classes, memberships, messages, documents, and board events.
- GitHub Actions workflow for analysis, tests, Android APK/AAB, and Web builds.

## Requirements

- Flutter stable 3.47 or newer (the code uses the standalone `material_ui` package).
- Dart version supported by the selected Flutter stable release.
- A Supabase project for real phone authentication and database features.

## Local setup

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

## Supabase setup

1. Create a Supabase project.
2. Apply `supabase/migrations/001_initial_schema.sql` in the SQL Editor.
3. Enable Phone authentication and configure an SMS provider in Supabase Auth.
4. Configure the app with the project URL and **publishable key**. Never put a Supabase service-role key in a client app.

For local runs, pass build-time values:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY
```

For GitHub Actions, add the values as repository secrets and pass them as `--dart-define` only when a build actually needs a configured backend. The current CI intentionally builds in demo mode so secrets are not required to validate the UI foundation.

## Important implementation status

This repository is a foundation, not a production-ready calling/teaching platform yet. The following still require implementation and integration: real-time chat, WebRTC calls, group call infrastructure, PDF rendering and cloud upload, synchronized multi-user whiteboard, verified Quran/Qaida content, AI translation, and academy billing/management. The local whiteboard currently draws only in the current device session.

## Build pipeline

GitHub Actions runs `flutter analyze`, `flutter test`, Android APK, Android App Bundle, and Web builds. It generates the Android and Web platform folders on the runner because this source archive keeps generated platform scaffolding out of the repository.
