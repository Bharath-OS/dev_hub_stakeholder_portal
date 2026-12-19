# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.6.0+1] - 2026-12-19

### Changed

- Stakeholder access now requires an explicit accept or decline per workspace.
- Invite links use `/invite?workspaceId=&inviteId=&inviteToken=`.
- Sign-in without a link opens a home list of accepted projects and pending invitations.
- Progress data is readable only after `Workspaces/{workspaceId}/Stakeholders/{email}.status == accepted`.
- Root `Stakeholders/{email}` is no longer used for access or FCM token storage.

## [0.5.0+1] - 2026-12-17

### Added

- Flutter Web stakeholder portal with Clean Architecture (`auth`, `projects`, `portal`, `notifications`).
- DevHub design tokens (`AppColors`, `AppTextStyles`, `AppTheme`) and shared widgets.
- Google sign-in (web popup) and `Stakeholders` email verification flow.
- One-page responsive dashboard: progress hero, KPIs, features, milestones, team, announcements.
- Login-only multi-project selection modal and header project switcher.
- Web push module (FCM) with `Stakeholders.fcmTokens` updates and service worker template.
- GoRouter redirects for login, no-access, and workspace guards.
- Docs: `docs/ui-prompts.md`, `docs/architecture-plan.md`, `docs/firestore-stakeholders-rules.md`.
- Test suite (19 tests): domain, data parsing, session behaviour, and widget states.