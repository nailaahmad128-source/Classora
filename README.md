# Classora

**Connect. Teach. Learn. Anywhere.**

Classora is an early Flutter foundation for a cross-platform communication and learning platform. It is a source-code foundation, not a production-ready calling or teaching service yet.

## Included in this foundation

- Flutter Android + Web application source (platform folders are generated in GitHub Actions)
- Responsive navigation for phone and wider screens
- Demo home dashboard
- Supabase phone OTP sign-in flow and auth-state gate
- Profile screen with sign-out when Supabase is configured
- Classroom whiteboard prototype with pen, highlighter, eraser, undo and clear
- PDF file selection (selection only; no PDF page viewer or cloud upload yet)
- Initial Supabase schema with profiles, classes, memberships, messages, documents and board events
- Profile creation trigger and class-owner membership trigger
- Row Level Security policies for the included tables
- Realtime publication setup for class messages and board events
- GitHub Actions workflow for analyze, tests, APK, AAB and Web builds

## Not yet implemented

Do not market these as working features until implemented and tested:

- Actual audio/video calls and screen sharing
- Realtime private chat and contact discovery
- Multi-user live whiteboard synchronization
- PDF rendering, persistent upload and document page synchronization
- Verified Quran and Qaida digital library and licensed content
- Quran word-position mapping and tajweed tools
- Push notifications, translation, subscriptions and academy billing
- Production moderation, child-safety and privacy workflows

## Requirements

- Flutter stable with Dart 3.3 or newer
- A Supabase project for phone OTP and backend features

## GitHub Actions

The workflow generates Android and Web platform scaffolding with `flutter create --platforms=android,web --project-name classora .`, then runs dependency resolution, static analysis, tests and release builds. No local Flutter build is required if using GitHub Actions.

## Supabase setup

1. Create a Supabase project.
2. Enable Phone Auth and configure an SMS provider.
3. Run `supabase/migrations/001_initial_schema.sql` in the Supabase SQL Editor.
4. Provide the project URL and public anon key to the build:

```bash
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLIC_ANON_KEY
```

The anon/public key is designed for client use with correct Row Level Security. Never put the Supabase service-role key in a mobile app, Web app or public repository.

## Current UI behavior

Without Supabase credentials, the app opens in demo mode so the interface can be reviewed. With Supabase configured, the app shows phone sign-in until the user authenticates, then opens the main navigation.

The classroom currently demonstrates local drawing and PDF file selection only. It does not yet transmit drawing events to another user or render the selected PDF pages.
