# Architecture plan — DevHub Stakeholder Web Portal

## Overview

Flutter Web stakeholder portal using **Clean Architecture**, **Riverpod** dependency injection, **GoRouter** navigation, and **fpdart** `Either<Failure, T>` for error handling. Design tokens (`AppColors`, `AppTextStyles`, `AppTheme`) match `dev_hub`.

## Layer layout

```
lib/
  core/
    constants/          # AppColors, AppTextStyles, AppTheme
    error/              # Failure types
    network/            # ConnectivityService
    router/             # GoRouter + redirect guards
    widgets/            # Shared UI components
    di/providers.dart   # Riverpod providers
  features/
    auth/               # Google sign-in, Stakeholders verification
    projects/           # Workspace summaries, login-only project picker
    portal/             # Dashboard, progress, tasks, team, milestones
    notifications/      # FCM web tokens → Stakeholders.fcmTokens
  firebase_options.dart # Non-secret template (dart-define placeholders)
  main.dart / app.dart
```

Each feature uses `domain/`, `data/`, and `presentation/` where applicable.

## Auth & access

1. `FirebaseAuth.signInWithPopup(GoogleAuthProvider())` via `AuthRemoteDataSource`.
2. Load `Workspaces/{workspaceId}/Stakeholders` invites for the signed-in email. Access to a project report requires `status == accepted`.
3. Missing doc, `active == false`, or empty `workspaceIds` → `/no-access`.
4. On success, merge `authUid`, profile fields, `lastLoginAt`.

## Portal data

- Progress: `(done + 0.5 × in_review) / total` (same as `dev_hub`).
- Tasks loaded from all `Workspaces/{id}/Teams/{teamId}/Tasks` documents.
- Field names include spaced legacy keys from production (`Name`, `Avatar Url`, `team lead ids`, etc.).

## Routing

| Route | Purpose |
|---|---|
| `/login` | Google sign-in |
| `/no-access` | Unauthorized stakeholder |
| `/logged-out` | Post sign-out confirmation |
| `/portal/:workspaceId` | Dashboard |

Redirects: unauthenticated → login; non-stakeholder → no-access; invalid workspace → allowed workspace.

## Multi-project UX

- **Login-only modal** when `workspaceIds.length > 1` and no selection yet (`SessionState.shouldShowProjectPicker`).
- **Header switcher** for later changes (no modal).
- Logout confirmation dialog → `/logged-out`.

## Notifications

`features/notifications/` wraps `firebase_messaging` with graceful degradation when VAPID key or browser support is missing (`NoopNotificationsRepository` in tests / unsupported environments).

## TDD

Unit tests: progress calculator, stakeholder verification, task parsing, session picker flag.

Widget tests: login, offline banner, project selection modal, shared widgets, responsive probe.

Run: `flutter test`, `flutter analyze`, `flutter build web`.

## Versioning

SemVer `0.5.0+1` — MVP combining scaffold, auth, portal dashboard, notifications module, UI states, and responsive layout (see `CHANGELOG.md`).