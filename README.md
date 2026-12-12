# Classora — Professional Foundation v1.0

A clean, responsive Flutter foundation for a global learning and communication product.

## Included

- Responsive mobile, tablet and desktop application shell.
- WhatsApp-inspired simplicity with Classora's own teal identity.
- Light and dark Material 3 themes.
- Home, Messages, Classroom, Library and Profile starter screens.
- Feature-first project organization.
- Separation of UI from future data/repository layers.
- Demo content that does not require Supabase or API credentials.
- Widget tests and GitHub Actions checks.
- Android APK, Android App Bundle and Web build jobs.

## Important scope note

This is a **working UI and architecture foundation**, not a finished WhatsApp/Zoom replacement.
Phone OTP, production chat delivery, video calls, Quran page assets, collaborative PDF annotation,
cloud synchronization, translation APIs and production security require backend configuration
and separate implementation phases. No fake live-service functionality is claimed.

## Requirements

- Flutter stable (Dart 3.6 or newer)
- Git
- Android Studio or another Flutter-capable IDE for local Android development

## First run

```bash
flutter create --platforms=android,ios,web --project-name classora .
flutter pub get
flutter analyze
flutter test
flutter run
```

The `flutter create` command generates platform runner folders for the current Flutter SDK.
Review generated platform files before committing them.

## GitHub Actions

The workflow at `.github/workflows/build.yml` generates Android and Web platform folders,
installs dependencies, runs formatting checks, analysis and tests, then builds APK, AAB and Web.

Add no secrets for the demo foundation. When Supabase or another provider is integrated later,
store credentials in GitHub Actions Secrets and never commit service-role keys.

## Architecture

```text
lib/
  app/
    classora_app.dart
  core/
    navigation/
    theme/
    widgets/
  features/
    home/presentation/
    messages/presentation/
    classroom/presentation/
    library/presentation/
    profile/presentation/
  main.dart
test/
  widget_test.dart
```

Each feature should grow into its own presentation, domain (when needed), and data layers.
Use repositories as the source of truth for remote/local data. Keep widgets focused on rendering.

## Engineering rules

1. Do not put backend calls directly inside build methods.
2. Keep API credentials out of the client app.
3. Add unit tests for repositories and view models.
4. Add widget tests for important user journeys.
5. Profile performance in release/profile mode on real devices.
6. Do not make CI auto-edit and push source code. CI should validate changes and report failures.
7. Integrate one feature at a time; do not replace working modules without an audit.

## Brand tokens

- Primary teal: `#176B63`
- Accent teal: `#2B8C7D`
- Warm highlight: `#D7A84B`
- Light surface: `#F5F7F6`
- Main text: `#202B2A`

The theme is centralized in `lib/core/theme/classora_theme.dart`.
