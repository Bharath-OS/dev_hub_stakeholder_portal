# Remaining implementation and test report

This branch is a test-first handoff. The new unit, widget, and flow tests describe the required behavior. Many of them are expected to fail until the product code is updated. Do not weaken the tests to match the current bugs.

Design tokens that were missing as dedicated contracts were added:

- `lib/core/constants/app_spacing.dart`
- `lib/core/constants/app_radii.dart`
- `lib/core/constants/app_contrast.dart`
- `AppColors.captionText`, `AppColors.strongBorder`, `AppColors.progressTrack`, `AppColors.skeletonBase`

`AppColors`, `AppTextStyles`, `AppLayout`, and `AppTheme` already existed. Screens still use the older caption, border, skeleton, and progress-track colors, so token adoption tests should fail until the UI is updated.

CI is disabled on this branch on purpose. Re-enable `.github/workflows/flutter_ci.yml` after the failing tests pass.

## Current suite result

`flutter analyze` is clean. `flutter test` currently finishes with **122 passed and 45 failed** after the original session-defaults check is kept. The failures are the intended red tests for bugs that are still in the product code. Existing passing tests should stay green.

## Test files

- `test/support/portal_test_harness.dart`
- `test/core/constants/design_tokens_test.dart`
- `test/core/router/app_router_redirect_test.dart`
- `test/core/router/portal_redirect_behavior_test.dart`
- `test/features/auth/presentation/session_bootstrap_edge_test.dart`
- `test/features/invites/data/invite_error_mapping_test.dart`
- `test/features/invites/data/stakeholder_access_write_test.dart`
- `test/features/invites/domain/invite_link_edge_cases_test.dart`
- `test/widget/session_and_access_flow_test.dart`
- `test/widget/invite_access_flow_test.dart`
- `test/widget/status_screens_redesign_test.dart`
- `test/widget/layout_and_contrast_test.dart`
- `test/widget/home_and_portal_flow_test.dart`

## What tests cannot fully prove

These items need manual, Firebase, or visual checks. The automated tests cover the Dart-side contract only.

1. Live Firestore rules on `devhub-d1367`. A get of another user's invite, or of a deleted invite, often returns `permission-denied` instead of not-found. Widget tests can simulate that failure, but they cannot prove the deployed rules.
2. Google popup, redirect fallback, COOP, and Auth domain branding (`devhub-d1367.firebaseapp.com`, missing `__/firebase/init.json`).
3. Real session persistence across browser restarts. Tests fake `AuthRepository`.
4. Email delivery and admin re-invite token rotation in the mobile app. The portal has no token expiry field.
5. Visual QA of Inter rendering, phone layout, and contrast on the hosted site.
6. Hosting deploy to `https://devhub-stakeholders.web.app`.
7. Push notification permission prompts in a real browser.
8. Pre-auth invite preview. Current rules hide workspace name and inviter until Google sign-in. Changing that needs a rules or contract change, not only portal UI.

## Current invite behavior

1. The emailed link is `/invite?workspaceId=&inviteId=&token=`.
2. Signed-out users are sent to login and the invite URL should be preserved.
3. After sign-in, the portal reads `Workspaces/{workspaceId}/Stakeholders/{inviteId}`.
4. The URL token must match `inviteToken`, and the Google email must match the invite email.
5. Pending invites still require Accept or Decline. Firestore does not grant report reads before `status == accepted`.
6. After accept, the portal writes `StakeholderAccess/{uid}` and should open that project.
7. Home lists invites for the signed-in email. Home accept currently does not require the email-link token.

Tokens do not expire after a few days. An old link fails when the token no longer matches, the invite doc was replaced, the signed-in account is not the invitee, or the read is denied.

## Feature tasks

### 1. Stop the no-access redirect loop

The live crash is `GoException: redirect loop detected /no-access => /home => /no-access`.

1. In `lib/core/router/app_router.dart`, a signed-in user with no invites may stay on `/no-access`. Do not send `/no-access` to `/home`.
2. `/home`, `/`, `/login`, and logo taps for that user should end on `/no-access`, not bounce.
3. Add a GoRouter `errorBuilder` so unknown routes and any remaining redirect failure show a centered page, never the default Page Not Found text.
4. Invite **Go to home** must be safe when the account has no invites.
5. Keep invite links reachable for a signed-in user with no invites, because the invite screen is how a first-time invitee gets access.
6. Edge cases: declined-only accounts still have invite docs, so they are not the empty-invite case. They must not crash. Unknown routes must not crash.

### 2. Restore the session and send people to the right first screen

1. Opening `/` must wait for Firebase session restore.
2. Signed out: landing or login.
3. Signed in with accepted or pending invites: home, listing those workspaces.
4. Signed in with no workspace access: the no-access page.
5. Do not leave a restored signed-in user on the public landing page after bootstrap.
6. Edge cases: slow auth restore, bootstrap timeout, and redirect sign-in returning to the app. A later auth event must recover the session.

### 3. Redesign the no-access and error screens

1. Center the message on the screen at desktop and phone widths.
2. Copy: `You don't have access to any workspaces. Ask a workspace admin to invite you as a stakeholder.`
3. Show the signed-in email.
4. Actions: sign in with another account, and log out.
5. If invite loading failed, show that error and a retry or switch-account path. Do not reuse the empty-access copy.
6. Use the same centered status layout for logged-out, unknown route, and invite-unavailable states.
7. These pages must scroll on short viewports.

### 4. Repair invite identity, token, and return-URL handling

1. Preserve the full invite URL through login, including when the current account has no invites.
2. A signed-in user on `/login?redirect=/invite?...` with zero invites must open the invite flow, not drop the URL and go to no-access.
3. If the invite read is denied, show the signed-in email and **Switch account**. Do not only offer **Go to home**. Production rules hide other people's invite docs, so the old `Switch to {email}` message often never appears.
4. Keep token checks on the email-link path. A mismatched or empty token is invalid. There is no age-based expiry.
5. Pending invite: show Accept and Decline, then open that project after accept.
6. Already accepted invite with matching identity: skip the Already accepted interstitial and open `/portal/{workspaceId}`.
7. Already accepted but `linkedAuthUid` does not match this account: do not claim the project can be opened.
8. Declined or unknown status: explain the state and offer a safe next action.
9. Missing ids or token: invalid link message.
10. Map Firestore errors by code, not only by searching `toString()`.
11. Edge cases: `inviteToken` query alias, query reload when the link changes, repeat Accept taps, and accept navigation that does not complete.

### 5. Keep project access consistent after accept

1. Report reads still require accepted status, matching email, matching `linkedAuthUid`, and `StakeholderAccess/{uid}`.
2. `ensureReportAccess` failures during invite listing must not be swallowed without a later retry or a visible error.
3. Direct `/portal/:workspaceId` without accepted access must not show report data and must not crash.
4. Home Accept may stay tokenless, because the signed-in email already owns the listed invite. The email link remains token-checked.
5. Unverified email cannot accept or read progress.

### 6. Adopt the design tokens and fix layout

1. Use `AppSpacing` page paddings: 16 mobile, 24 tablet, 32 desktop. Invite and landing currently use 24 on mobile.
2. Use `AppRadii` for cards, chips, and pills.
3. Point caption and helper text at `AppColors.captionText` or another color that is at least 4.5:1 on the page, white cards, and chips.
4. Point card and control borders at `AppColors.strongBorder` so boundaries reach 3:1.
5. Point progress tracks at `AppColors.progressTrack`.
6. Point skeletons at `AppColors.skeletonBase`.
7. Give the primary-button loading spinner an explicit light color.
8. Uncomment the viewport meta tag in `web/index.html` and add `lang` on `<html>`.
9. Make landing, invite, and logged-out screens scrollable.
10. Stop feature-filter chips, compact KPI rows, and team grids from overflowing at 360, 600, and 768 widths.
11. Give filter chips and similar controls a 48px tap target.
12. Show overdue dates with the word Overdue, not color alone.
13. Replace the bare home empty sentence with a designed empty state.
14. Bundle Inter as a Flutter font, or stop setting `fontFamily: Inter` on widgets that cannot see the CSS font.
15. Align app bar and report toolbar edges with the desktop content column.

### 7. Tests the implementer should run

1. `flutter test` for the new unit, widget, and flow files.
2. Keep existing tests passing unless a test encoded the old buggy copy or loop.
3. `flutter analyze` after the implementation.
4. Manual browser pass on `/`, login, invite success, invite failure, no-access, home, and the project report at desktop and phone widths.
5. Re-enable CI on this branch only after the suite is green.

## Suggested implementation order

1. Routing loop and safe error page.
2. Invite return URL, switch account, already-accepted auto-open.
3. Session restore and no-access copy.
4. Token adoption, contrast, overflow, viewport, and font.
5. Access-write error handling and remaining edge cases.
6. Re-enable CI and deploy.
