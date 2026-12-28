# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.8.0+1] - 2026-12-28

### Added

- Project cards show organization, last updated date, and overdue count.
- Project reports can be refreshed, list every feature status, and expand long announcements.
- Phone team sections use a simple member list.

### Changed

- Layout widths, breakpoints, fallback labels, and spaced Firestore field names live in shared constants.
- The report progress note uses the same in-review credit as the progress calculation.
- Unused project picker, portal top bar, and legacy top-level stakeholder access code were removed.
- The portal stays on the light theme. The unused dark theme was removed because screens use the light color tokens.
- Log out asks for confirmation. A missing push key shows that updates are unavailable.
- Installed web apps can use any orientation.

## [0.7.2+1] - 2026-12-28

### Fixed

- Accepting an invitation no longer leaves the invite page stuck on a loading skeleton if navigation does not complete.
- One failed StakeholderAccess write no longer hides the rest of the invitation list.
- Invite pages reload when the link query changes, and unknown invite statuses are shown as unavailable instead of declined.
- Project reports wait for the signed-in invitation list, show a loading state on first paint, and keep the last report if a refresh fails.
- Empty task priorities no longer crash the report, open milestones are labeled Open, and team lists do not include every member when a team has no member ids.
- Announcements sort by pinned state and timestamp. Notification toggles reflect registration failures. Offline banners follow connectivity changes.
- Home accept and decline ignore repeat taps, decline asks for confirmation, and a failed card refresh keeps already loaded projects.
- Progress access now requires the signed-in account to match `linkedAuthUid`, which is what Firestore rules already enforce.

## [0.7.1+1] - 2026-12-27

### Fixed

- Login after an invite redirect shows invite-aware copy. Workspace name and inviter stay hidden before sign-in because Firestore invite reads require auth (see `docs/qa-invite-flow-notes.md`).
- Closing the Google popup resets the button to a retryable error instead of leaving “Signing in…”.
- Blocked popup / COOP-like popup failures fall back to redirect sign-in.
- Invite page shows `invitedBy` display name or email when present on the stakeholder doc.
- Login helper and footer text use stronger on-surface contrast tokens.

### Added

- Public landing/explainer page at `/`.

## [0.7.0+1] - 2026-12-20

### Changed

- Signed-in stakeholders land on Your Projects, including when they have only one project.
- The home screen shows the DevHub logo, portal name, notifications, and an account menu with the signed-in email and log out.
- Each project card shows the workspace image, name, admin names, and progress.
- Report dates are shown as readable dates instead of raw timestamps.

### Added

- DevHub logo as the site favicon and app icons.

## [0.6.3+1] - 2026-12-20

### Fixed

- Invite links such as `/invite?workspaceId=&inviteId=&token=` now open the invite route. The portal uses path URLs instead of hash URLs.

## [0.6.2+1] - 2026-12-20

### Fixed

- Sign-in lists nested workspace invitations instead of the old root `Stakeholders/{email}` document.
- Invite load failures show the permission or query error instead of a generic no-access message.
- After accept, the portal writes `Workspaces/{workspaceId}/StakeholderAccess/{uid}` so report reads can be granted.

### Added

- Firestore rules, collection-group indexes, and Hosting config for the stakeholder site.

## [0.6.1+1] - 2026-12-19

### Changed

- Invite links now use `token` to match the emailed URL, and `inviteId` is the stakeholder document id.
- Invite preview reads `workspaceName` from the stakeholder document.
- Accept and decline write only `status`, `linkedAuthUid`, and `respondedAt`.
- After accept, report access also requires `linkedAuthUid` to match the signed-in user when that field is set.

## [0.6.0+1] - 2026-12-19

### Changed

- Stakeholder access now requires an explicit accept or decline per workspace.
- Invite links use `/invite?workspaceId=&inviteId=&token=`.
- Sign-in without a link opens a home list of accepted projects and pending invitations.
- Progress data is readable only after `Workspaces/{workspaceId}/Stakeholders/{stakeholderId}.status == accepted`.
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