# DevHub Stakeholder Web Portal

Read-only **Flutter Web** portal for external stakeholders to view project progress, active work, team members, milestones, and announcements from the DevHub Firestore backend.

## Features

- Google sign-in (popup with redirect fallback) and per-workspace invite accept/decline
- Public landing page at `/`, invite-aware login copy, and a home screen of accepted projects
- Home project cards show workspace image, admins, and progress
- Progress formula aligned with `dev_hub`: `(done + 0.5 × in_review) / total`
- Responsive layout (mobile / tablet / desktop) and a light theme
- UI states: loading, empty, error, offline, unauthorized
- Web push (FCM) token registration on `Stakeholders.fcmTokens` (optional)

## Requirements

- Flutter SDK `^3.12.2` (stable)
- Firebase project shared with `dev_hub` (Auth: Google, Firestore, Cloud Messaging)

## Local development

```bash
flutter pub get
flutter run -d chrome \
  --dart-define=FIREBASE_API_KEY=your_key \
  --dart-define=FIREBASE_APP_ID=your_app_id \
  --dart-define=FIREBASE_MESSAGING_SENDER_ID=your_sender_id \
  --dart-define=FIREBASE_PROJECT_ID=your_project_id \
  --dart-define=FIREBASE_AUTH_DOMAIN=your_project.firebaseapp.com \
  --dart-define=FIREBASE_STORAGE_BUCKET=your_project.appspot.com \
  --dart-define=FIREBASE_VAPID_KEY=your_web_push_vapid_key
```

Run tests without Firebase:

```bash
flutter test
flutter analyze
flutter build web --dart-define=USE_FIREBASE=false
```

`USE_FIREBASE=false` is for `flutter build web` and tests. A browser run with that flag shows that Firebase is turned off, because sign-in and project data need Firebase.

## Firebase setup

1. **Web app** — Register the portal in Firebase Console → Project settings → Your apps → Web. Copy config into `--dart-define` values (see `lib/firebase_options.dart`).
2. **Authentication** — Enable **Google** sign-in provider.
3. **Firestore** — The mobile app creates `Workspaces/{workspaceId}/Stakeholders/{stakeholderId}` invites with an auto id, `status: pending`, `inviteToken`, `email`, and `workspaceName`. Email links are `/invite?workspaceId=&inviteId=&token=`. See `docs/firestore-invite-rules.md`.
4. **Security rules and indexes** — `firestore.rules` and `firestore.indexes.json` grant invitee reads, accept/decline, and report reads after accept. Pending invites cannot read progress data. See `docs/firestore-invite-rules.md`. Deploy with `firebase deploy --only firestore,hosting` after a web build. Hosting is pinned to the `devhub-stakeholders` site.
5. **Web Push / FCM**
   - Firebase Console → Project settings → Cloud Messaging → **Web Push certificates** → generate a key pair (VAPID).
   - Pass the public key as `--dart-define=FIREBASE_VAPID_KEY=...`.
   - Update placeholders in `web/firebase-messaging-sw.js` for production (or inject at deploy time).
   - Ensure hosting serves `firebase-messaging-sw.js` at the site root.

## Project structure

See `docs/architecture-plan.md` and `docs/ui-prompts.md`.

## License

Private — Bharath-OS / DevHub.