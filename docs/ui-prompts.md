# DevHub Stakeholder Web Portal: UI prompts + TDD / versioning plan

Product: a one-page, responsive Flutter Web portal where external stakeholders (clients) sign in with Google and see a project's development progress, the people building it, and the features currently being worked on.

Reference files (attach all three to the cloud agent):
- `devhub-design-tokens.md`: verbatim `AppColors`, `AppTextStyles`, `AppTheme`, dependency versions.
- `devhub-firestore-schema.md`: exact Firestore paths, field names, enums, progress formula, proposed `Stakeholders` schema and rules.
- this file.

> Note on prompt source: the user suggested asking Claude in the browser to generate the UI prompts. This environment has no browser, so the prompts below were written directly from dev_hub's own design tokens and data model. They can be re-checked against Claude later if wanted.

---

## 0. Global design system (applies to every screen; paste at the top of every UI prompt)

**Consistency rules**
- Use **only** colours from `lib/core/constants/app_colors.dart` (`AppColors.*`). Never write raw hex or `Colors.*` (except `AppColors.transparent`). Every colour must have an intent, listed below.
- Use **only** `AppTextStyles` (`display`, `displayMobile`, `heading`, `title`, `body`, `bodyMedium`, `caption`, `button`, `overline`). Change colour only via `.copyWith(color: AppColors...)` with a token.
- Follow the system theme (light/dark), like dev_hub's `AppTheme`. Dark mode uses dev_hub's `darkTheme` ColorScheme values; check contrast of every text/background pair (WCAG AA: 4.5:1 body, 3:1 large text and icons).
- Material 3, Inter font, 8-pt spacing grid (4, 8, 12, 16, 24, 32, 48), corner radii 12 (cards, menus) and 999 (pills), 1px borders in `AppColors.border` (light) / `outlineVariant` (dark), very soft shadows only.
- Minimum tap target 48×48. Visible keyboard focus ring in `AppColors.primary`. Semantic labels for screen readers. Status is never shown by colour alone: always pair colour with text or an icon.

**Colour intent map**
| Token | Intent |
|---|---|
| `primary` / `primaryContainer` | Brand, primary buttons, active nav, progress fill, selected project |
| `onPrimary` | Text/icons on primary fills |
| `primaryFixed` / `onPrimaryFixed` | Selected list item / current-project highlight background and its text |
| `overviewGradient` (`overviewGradientStart` → `overviewGradientEnd`) | Hero progress card background only |
| `background` / `surface` | Page background |
| `surfaceContainerLowest` | Cards on the page |
| `surfaceContainerLow` | Scaffold background, skeleton base |
| `surfaceContainer` / `surfaceContainerHigh` | Hover / pressed states, chips |
| `onSurface` / `headingTextColor` | Headings and primary text |
| `onSurfaceVariant` / `mutedTextColor` | Body and secondary text |
| `outline` | Captions, placeholder icons |
| `outlineVariant` / `border` | Dividers, card borders, input borders |
| `secondary` / `secondaryContainer` / `onSecondaryContainer` | Neutral chips (To Do), role labels |
| `success` / `successContainer` / `onSuccessContainer` | Done status, merged PR, completed milestone |
| `info` / `infoContainer` / `onInfoContainer` | In Progress status, open PR |
| `warning` / `warningContainer` / `onWarningContainer` | In Review status, offline banner, due soon |
| `error` / `errorContainer` / `onErrorContainer` | Errors, overdue, critical priority, destructive logout confirm |
| `tertiaryFixed` / `onTertiaryFixed` | High priority accent (sparingly) |

**Status → colour mapping (use everywhere)**
- To Do (`open`): `secondaryContainer` bg + `onSecondaryContainer` text
- In Progress (`in_progress`): `infoContainer` bg + `onInfoContainer` text
- In Review (`in_review`): `warningContainer` bg + `onWarningContainer` text
- Done (`closed`): `successContainer` bg + `onSuccessContainer` text
- Priority: critical → `errorContainer`/`onErrorContainer`; high → `tertiaryFixed`/`onTertiaryFixed`; medium → `primaryFixed`/`onPrimaryFixed`; low → `secondaryContainer`/`onSecondaryContainer`
- Linked PR: open → info; merged → success; closed unmerged → secondary

**Responsive breakpoints**
- Mobile: < 600 px. 16 px page padding, single column, `displayMobile` for the hero number, top bar collapses actions into an overflow menu except the project switcher.
- Tablet: 600–1023 px. 24 px padding, two-column grids where useful.
- Desktop: ≥ 1024 px. Content max width 1200 px centred, 32 px padding; progress + milestones side by side; people section as a grid of 3–4 cards.
- Test at 360×800, 768×1024, 1280×800 and 1440×900. No horizontal overflow at any width; long names ellipsize.

**Shared components** (build once in `core/widgets` or `shared/presentation/widgets`): `PortalTopBar`, `SectionCard`, `StatusChip`, `PriorityChip`, `PrBadge`, `MemberAvatar` (image with initials fallback on `primaryFixed`), `SkeletonBox`, `StateView` (icon + title + message + optional action), `OfflineBanner`, `PrimaryButton`, `SecondaryButton`.

---

## 1. Google Sign-In Authentication screen

**Prompt**
> Design the DevHub Stakeholder Portal sign-in screen in Flutter Web, following the Global design system above. Layout: page background `AppColors.background` (dark: theme dark scaffold). On desktop, a centred card (max width 440, `surfaceContainerLowest`, 12 px radius, 1 px `border`, padding 32); on mobile the card goes edge-to-edge with 16 px margins. A soft `softAccentGradient` panel may sit behind the card on desktop only.
> Content, top to bottom: DevHub logo (48 px), overline "STAKEHOLDER PORTAL" (`AppTextStyles.overline`), title "Welcome to DevHub" (`heading`; `displayMobile` on desktop), body "Sign in with the Google account your project admin added as a stakeholder." (`body`). Then a full-width outlined "Continue with Google" button (height 48, white/`surfaceContainerLowest` fill, 1 px `outlineVariant` border, Google "G" icon, label in `AppTextStyles.button.copyWith(color: AppColors.onSurface)`). While signing in, the button shows a small progress indicator and is disabled. Footer caption: "Access is read-only and limited to projects shared with you." (`caption`).
> States on this screen: loading (button spinner), error (inline banner: `errorContainer` bg, `onErrorContainer` text and icon, e.g. "Sign-in was cancelled. Please try again."), offline (`OfflineBanner` at top: `warningContainer` bg, `onWarningContainer` text, "You're offline. Check your connection."). Support light and dark mode and all breakpoints.

**Unauthorized / no-access state (after Google sign-in)**
> Full-screen state using `StateView`: a lock/person-off icon in a 72 px circle (`errorContainer` bg, `onErrorContainer` icon), title "No project access" (`heading`), message "The Google account {email} isn't registered as a stakeholder for any project. Ask your project admin to add this email, then try again." (`body`), primary button "Sign in with another account" (`primary` bg, `onPrimary` text) and text button "Log out". Centred, max width 480, responsive.

## 2. Login-only Multi-Project Selection modal

**Prompt**
> Design a modal dialog shown **only right after login** when the stakeholder has more than one workspace in `Stakeholders.workspaceIds`. Never show it on refresh or project switch. Desktop/tablet: centred dialog, width 520, `surfaceContainerLowest`, 16 px radius, padding 24. Mobile: full-width bottom sheet with top radius 16 and a drag handle.
> Header: title "More than one project detected" (`title`), subtitle "Please select one to continue." (`body`). List of project options: each row is a card-like tile (min height 64, 12 px radius, 1 px `border`) with the workspace avatar (40 px, initials fallback), workspace `Name` (`bodyMedium` in `onSurface`), `Organization Name` and team count (`caption`), and a chevron in `outline`. Hover: `surfaceContainer`. Selected/pressed: `primaryFixed` bg with `onPrimaryFixed` text and a check icon in `primary`. Selecting navigates to that project's portal. The modal cannot be dismissed without choosing (no close icon); Esc does nothing. Keyboard navigable. Loading: 3 skeleton rows. Error loading workspace names: inline `StateView` with Retry.

## 3. One-page Stakeholder Portal dashboard

### 3a. Top bar
> Sticky top bar, height 64 (56 mobile), `surfaceContainerLowest` bg, bottom 1 px `border`. Left: DevHub logo + "DevHub" (`title`) and, on desktop, a divider and the current workspace `Name` (`bodyMedium`). Right side, in order: **project switcher** (only a dropdown when the stakeholder has >1 project; with one project show a static pill with the project name), **notification bell/toggle**, **account menu**.
> - Project switcher: outlined pill button (1 px `outlineVariant`, 999 radius) with the current project avatar (24 px), name (`bodyMedium`), and expand icon. Menu uses dev_hub popup menu style (12 px radius, `border`, elevation 8). Current project row highlighted `primaryFixed`/`onPrimaryFixed` with a check. Switching updates the URL (`/portal/:workspaceId`) and reloads data; it does not reopen the login modal.
> - Notifications: bell icon button with a small dot in `primary` when enabled. Clicking opens a small menu: "Push notifications" with a switch, and status text "Enabled" / "Blocked in browser" / "Not supported". Asking permission happens only after the user turns the switch on.
> - Account menu: stakeholder avatar (32 px) → menu with name + email (`caption`), and "Log out".
> - Mobile: project switcher stays visible (name may ellipsize); bell and account stay as icons.

### 3b. Logout confirmation
> Dialog (max width 400, `surfaceContainerLowest`, 16 px radius): icon in `primaryFixed` circle, title "Log out?" (`title`), message "You'll need to sign in with Google again to view your projects." (`body`), actions: text button "Cancel" (`onSurfaceVariant`) and filled "Log out" (`primary` bg, `onPrimary`; use `error` only if treated as destructive). After logout, go to `/login`. Optionally a dedicated `/logged-out` screen: `StateView` with check icon (`successContainer`), "You've been logged out", and "Sign in again" button.

### 3c. Project header + progress hero
> Below the top bar: workspace avatar (56 px), `Name` (`display` desktop / `displayMobile` mobile), `Description` (`body`, max 2 lines), and caption "Last updated {Updated At} · {Organization Name}".
> Hero card with `overviewGradient` background, 16 px radius, padding 24, white text (`onPrimary`): overline "OVERALL PROGRESS", big percentage "68%" (`display`, `onPrimary`), label "{done} of {total} tasks done" , a progress bar (track white at 24% opacity is not an AppColors token, so use `primaryFixed` as track and `onPrimary` as fill), and caption "Includes 50% credit for in-review". Empty: "No tasks yet".
> Next to it on desktop (below on mobile/tablet), four KPI tiles in a row (2×2 on mobile): To Do, In Progress, In Review, Done. Each tile: `surfaceContainerLowest` card, coloured status dot/icon using the status mapping, count (`heading`), label (`caption`). A fifth small tile "Overdue" appears only if > 0, in `errorContainer`/`onErrorContainer`.

### 3d. Milestones
> Section card "Milestones" with count. Each milestone row: title (`bodyMedium` `onSurface`), state chip (Open → info, Closed → success), due date (`caption`; overdue open milestone due date in `error`), progress bar (`primary` fill on `surfaceContainerHigh` track) and "{closedIssueCount} of {open+closed} issues closed" (`caption`). Sort open first, then by due date. Empty: "No milestones yet".

### 3e. Current features / active work
> Section card "Currently in progress" with a count. Shows tasks with `state` `in_progress` or `in_review`, In Review first, then by `updated_at` desc. Desktop: table-like list or 2-column cards; mobile: stacked cards. Each item: title (`bodyMedium` `onSurface`), team name (`caption`), `StatusChip`, `PriorityChip`, assignee avatars (max 3 + "+N"), `PrBadge` when `linked_pr` exists ("PR #12 · Open/Merged/Closed", links to `html_url` in a new tab), due date (overdue in `error`), "Updated {relative time}". Optional filter chips: All / In Progress / In Review. Empty: "No features are in progress right now."

### 3f. People building the project
> Section "The team". Group by team (`Workspaces/{ws}/Teams`), team header: team avatar, `name`, "{members count} members". Member cards grid (desktop 4, tablet 3, mobile 1–2 columns): avatar 48 px, `member_name` (`bodyMedium` `onSurface`), GitHub `login` (`caption`), role chip (`secondaryContainer`/`onSecondaryContainer`; Team Lead gets `primaryFixed`/`onPrimaryFixed`). Team leads first. Never show member emails. Empty: "No team members added yet".

### 3g. Latest updates (optional)
> Pinned and recent `Announcements`: title, body (max 3 lines), author `createdByName`, date. Hide the section if empty.

Page order: header → hero + KPIs → current features → milestones → people → updates. Footer caption "Read-only stakeholder view · DevHub".

## 4. UI states (every data-driven area supports all of these)

| State | Design |
|---|---|
| **Loading** | Skeleton layout mirroring the real page: skeleton top bar, hero block, KPI tiles, list rows, avatar circles. Base `surfaceContainerLow`, highlight `surfaceContainerHigh`, subtle shimmer. No spinners in the middle of content except buttons. |
| **Success** | Full dashboard as designed. Data streams update live. |
| **Empty: no projects** | Stakeholder exists but `workspaceIds` is empty → `StateView`: folder icon in `primaryFixed` circle, "No projects shared yet", "Your admin hasn't shared a project with you yet.", Log out button. |
| **Empty: project not found** | Workspace id in URL isn't in `workspaceIds` or was deleted → "This project isn't available", button "Back to my projects". |
| **Empty: no tasks / no active features / no members / no milestones** | Per-section empty views with muted icon (`outline`), one-line message (`body`), no action. |
| **Error** | `StateView`: error icon in `errorContainer` circle, "Something went wrong", short message (permission denied → "You don't have access to this project."), filled "Retry" button. Section-level errors stay inside their card so the rest of the page still shows. |
| **Offline** | Persistent `OfflineBanner` under the top bar (`warningContainer`/`onWarningContainer`, wifi-off icon, "You're offline. Showing the last loaded data."). If nothing was loaded: full `StateView` "No internet connection" with "Retry". Banner disappears automatically when back online. |
| **Unauthorized** | Not signed in → redirect `/login`. Signed in but not a stakeholder → Unauthorized screen (section 1). |
| **Signed out** | `/login`, or optional `/logged-out`. |

Routes (GoRouter): `/login`, `/no-access`, `/portal` (redirects to first/selected workspace), `/portal/:workspaceId`, `/logged-out`. Redirect logic: unauthenticated → `/login`; authenticated non-stakeholder → `/no-access`; stakeholder with a workspace not in `workspaceIds` → own project or "not available".

---

## 5. Architecture

Clean Architecture per feature, Riverpod for DI and state, GoRouter for navigation, `fpdart` `Either<Failure, T>` in repositories/usecases.

```
lib/
  core/        constants/ (app_colors.dart, app_text_styles.dart, theme.dart copied from dev_hub),
               error/failures.dart, router/ (app_router.dart, routes.dart, redirect), network/connectivity,
               widgets/ (shared components), theme/
  features/
    auth/        domain (Stakeholder entity, AuthRepository, VerifyStakeholder usecase, SignInWithGoogle, SignOut)
                 data (FirebaseAuthGoogleDataSource, StakeholdersFirestoreDataSource, StakeholderModel)
                 presentation (providers, login_screen, unauthorized_screen, logged_out_screen)
    projects/    domain (WorkspaceSummary, list stakeholder workspaces, selected project notifier)
                 data, presentation (project_selection_modal, project_switcher)
    portal/      domain (ProjectOverview, ProgressCalculator (same formula as dev_hub), TeamWithMembers, FeatureItem)
                 data (workspaces/teams/tasks/members/milestones/announcements readers)
                 presentation (portal_screen + section widgets, state views)
    notifications/ domain/data/presentation (FCM web permission, token registration into Stakeholders.fcmTokens, toggle)
  main.dart, firebase_options.dart
```
All Firestore reads use exact field names from the schema file (including spaced names like `"linked repo full name"`, `"Created At"`).

## 6. TDD workflow (mandatory)
1. Write failing unit/widget tests first; run them and confirm they fail.
2. Implement the minimum code to pass.
3. Refactor; keep `flutter analyze` clean and all tests green.
4. Commit only when tests pass.
Test targets: model parsing (spaced/legacy field names, state mapping), progress calculator (empty, mixed, in-review weight), stakeholder verification (not found, inactive, email case, unverified email), routing redirects, modal shown only once after login and only when >1 project, switcher hidden for one project, logout, each UI state widget, responsive layout at 360/768/1280 widths (no overflow), dark mode rendering. Use `mocktail` and Riverpod overrides.

## 7. Git and versioning (SemVer, tags per milestone)
- Default branch `main`; one feature branch per version; PR into `main` with description; **do not merge without the user's OK**.
- Conventional commits (`feat:`, `fix:`, `test:`, `chore:`, `docs:`). Update `pubspec.yaml` version and `CHANGELOG.md` at each milestone; annotated tag `vX.Y.Z`.

| Version | Branch | Scope |
|---|---|---|
| v0.1.0 | `feature/v0.1.0-scaffold-theme` | Flutter Web project, copied design tokens + theme, shared widgets, GoRouter skeleton, CI (analyze + test + web build) |
| v0.2.0 | `feature/v0.2.0-auth-stakeholders` | Google sign-in, `Stakeholders` verification, login / unauthorized / logged-out screens, auth redirects, rules snippet in `docs/` |
| v0.3.0 | `feature/v0.3.0-portal-dashboard` | Dashboard sections, progress calculator, login-only multi-project modal, top-right switcher, logout |
| v0.4.0 | `feature/v0.4.0-notifications-states-responsive` | Web push (FCM), notification toggle, all UI states, responsive + dark-mode polish, accessibility/contrast check |
| v1.0.0 | PR to `main` | Release notes, README (setup, Firebase web config, VAPID key, rules), final PR left open for review |

## 8. Token-efficient execution
- One cloud agent (`composer-2.5`, Auto if available) working sequentially through versions is cheapest. Use parallel agents only for independent pieces (e.g. shared widgets vs data layer) and only if time demands it.
- Give the agent the three brief files instead of making it re-read dev_hub.
- Keep PRs scoped per version so review is small.
