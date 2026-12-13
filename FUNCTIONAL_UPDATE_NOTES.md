# Classora functional UI update

This update preserves the existing backend, database migrations, Android build workflow, Gradle cache setup, and dependency versions from the supplied archive.

## Included in this update
- Home quick-access cards, welcome action, feature tiles, and notification action now open screens.
- Messages list supports opening local conversation screens, composing local demo messages, and creating local demo conversations.
- Classroom screen supports creating local demo classrooms and opening class sections.
- Library supports adding, searching, opening, and deleting local demo resource entries.
- Profile options open interactive detail pages; About opens app information.
- Added widget tests for navigation and core local interactions.

## Important integration boundary
The Flutter app still has no configured public backend URL, deployed PostgreSQL database, Firebase project, or user session. Therefore this update makes the existing interface navigable and interactive in local demo mode; it does not claim that messages, classes, uploads, authentication, push notifications, calls, or records are synchronized between real users/devices. Those require backend deployment, environment configuration, and Flutter API integration.

The existing backend and GitHub Actions workflows are retained unchanged. Build and test validation must run in GitHub Actions before replacing the installed APK.
