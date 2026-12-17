# DevHub Firestore schema (source: Bharath-OS/dev_hub @ development) + proposed Stakeholders schema

Inspected read-only through the GitHub connector. Sources: the data models under `lib/features/**/data/model(s)`, the datasources, `firestore.rules`, `lib/features/workspace/domain/workspace_task_progress.dart`, `docs/workspace_progress.md`, and `functions/`.

## 1. Collection tree

```
Users/{firebaseAuthUid}
Workspaces/{workspaceId}
  Workspaces/{workspaceId}/Members/{githubId}            (doc id = GitHub numeric id as string)
  Workspaces/{workspaceId}/Invitations/{invitationId}
  Workspaces/{workspaceId}/Milestones/{milestoneId}
  Workspaces/{workspaceId}/Announcements/{announcementId}
  Workspaces/{workspaceId}/Teams/{teamId}                 (teamId = GitHub team id)
    Workspaces/{workspaceId}/Teams/{teamId}/Tasks/{issueNumber}      (doc id = GitHub issue number)
      .../Tasks/{issueNumber}/Activities/{activityId}
    Workspaces/{workspaceId}/Teams/{teamId}/Issues/{issueId}         (legacy name, still allowed by rules)
    Workspaces/{workspaceId}/Teams/{teamId}/Members/{memberId}       (legacy team members)
    Workspaces/{workspaceId}/Teams/{teamId}/Messages/{messageId}     (team chat)
    Workspaces/{workspaceId}/Teams/{teamId}/Calls/{callId}           (voice/video calls)
Stakeholders/{stakeholderDocId}                             (NEW, proposed below)
```

All collection names are capitalised (`Workspaces`, `Teams`, `Tasks`, `Members`, `Milestones`, `Users`).

## 2. Documents and exact field names

### Users/{uid}
| Field | Type | Notes |
|---|---|---|
| `id` | string | Firebase Auth UID |
| `githubId` | int | GitHub numeric id. Rules resolve membership through this |
| `githubUsername` | string | GitHub login |
| `displayName`, `email`, `avatarUrl` | string | |
| `createdAt`, `lastSeen` | string (ISO 8601) | |
| `allOrganizations`, `ownOrganizations` | list<map> | |
| `currentOrganizationId`, `currentOrganizationLogin` | string | |
| `current_role` | string | |
| `workspaces` | list<string> | |
| `subscription` | map | |
| `fcmToken` (legacy `fcm_token`) | string | single token. `functions/notifications.py` reads it |
| notification preference fields | map | merged by `user_notification_preferences_datasource.dart` |

### Workspaces/{workspaceId}
| Field | Type | Notes |
|---|---|---|
| `Id` | string | |
| `Name` | string | workspace/project name. Use as the portal project title |
| `Description` | string | |
| `Organization Id` | | GitHub org id |
| `Organization Name` | string | GitHub org login |
| `Repository Name` | string | |
| `Avatar Url` (legacy `avatarUrl`) | string | project logo |
| `Admin Id` | string | legacy admin GitHub id |
| `adminUids` | list<string> | **GitHub ids as strings**, not Firebase UIDs |
| `memberUids` | list<string> | GitHub ids as strings (admins + members) |
| `number of teams` (legacy `numberOfTeams`) | int | |
| `Created At`, `Updated At` | string (ISO 8601) | spaced, capitalised |
| `githubAppInstallation` | map | `installationId`, `accountLogin`, `accountType`, `status` (`active`, `pending_approval`, `suspended`, `disconnected`), `repositorySelection`, `accessibleRepositories[]` (`id`, `fullName`, `name`), `pendingNewPermissions`, `updatedAt`. Internal; **do not show to stakeholders** |

### Workspaces/{wsId}/Members/{githubId}
| Field | Type | Notes |
|---|---|---|
| `id` | string | GitHub id |
| `workspace_id` | string | |
| `member_name` | string | display name |
| `login` | string | GitHub username. Tasks reference assignees by login |
| `email` | string | private; **do not show to stakeholders** |
| `avatar_url` | string | |
| `role` | string | role label, e.g. `Workspace Admin`, `Team Lead`, `Developer` (`RepoRoles` labels) or GitHub permission values `admin`, `maintain`, `pull` |
| `joined_at` | string (ISO 8601) | |
| `invited_by` | string? | |
| `team_ids` | list<string> | team ids the member belongs to |
| `team_roles` | map<teamId, role> | per-team role |

### Workspaces/{wsId}/Teams/{teamId}
Field names use **spaces and lowercase**:
| Field | Type | Notes |
|---|---|---|
| `id` | int | GitHub team id (doc id as string) |
| `workspace id` | string | |
| `name` (legacy `team name`) | string | |
| `org name` (legacy `organization.login`) | string | |
| `description` (legacy `team description`) | string | |
| `avatar url` | string | |
| `privacy`, `permission` | string | |
| `members count` (legacy `members_count`) | int | |
| `repos count` (legacy `repos_count`) | int | |
| `team slug` (legacy `slug`) | string | |
| `linked repo name` | string | |
| `linked repo full name` | string | `owner/repo` |
| `linked repo id` | int | numeric GitHub repo id (rename-safe matching) |
| `github repo connection status` | string | `connected`, `disconnected`, `no_access` |
| `created at`, `updated at` (legacy `created_at`, `updated_at`) | string (ISO 8601) | |
| `member ids` (legacy `members`) | list<string> | GitHub ids |
| `team lead ids` (legacy `team leads`) | list<string> | GitHub ids |

### Workspaces/{wsId}/Teams/{teamId}/Tasks/{issueNumber}
| Field | Type | Notes |
|---|---|---|
| `issueId` (legacy `issue_id`) | string | GitHub issue number as string |
| `github_issue_number` | int? | |
| `title` | string | feature/task name |
| `description` (legacy `body`) | string | |
| `assignees` (legacy `assignee`, comma-separated string) | list<string> | GitHub **logins** |
| `workspace_id` (legacy `workspaceId`) | string | |
| `team_id` (legacy `teamId`) | string | |
| `state` | string | `open` = To Do, `in_progress` = In Progress, `in_review` = In Review, `closed` = Done. Anything else maps to To Do |
| `milestone` | string? | milestone title |
| `milestoneId` (legacy `milestone_id`) | string? | |
| `priority` | string? | `critical`, `high`, `medium`, `low` (default medium) |
| `html_url` | string? | GitHub issue URL |
| `created_at`, `updated_at` (legacy camelCase) | string (ISO 8601) | |
| `dueDate` (legacy `due_date`) | string? | overdue = not done and dueDate before today |
| `linked_pr` (legacy `linkedPr`) | map? | `number`, `html_url`, `title`, `state` (`open`/`closed`), `merged` (bool), `author_login`, `updated_at` |
| `createdByLogin`, `createdByUid`, `createdByDisplayName` | string? | |
| `owner`, `repo` | string? | |

Status workflow: To Do → In Progress → In Review → Done; Done can be reopened to In Progress.

### .../Tasks/{issueNumber}/Activities/{activityId}
`type` (`created`, `updated`, `statusChanged`, `completed`, `deleted`, `prOpened`, `prMerged`, `prClosed`, `prApproved`, `assigneeChanged`), `message`, `actorLogin`, `actorUid`, `metadata` (map), `createdAt` (ISO string). Good source for a "Recent activity" feed (optional).

### Workspaces/{wsId}/Milestones/{milestoneId}
`id`, `workspaceId`, `title`, `description`, `dueDate` (ISO string?), `state` (`open`/`closed`), `openIssueCount`, `closedIssueCount`, `owner`, `repo`, `createdBy`, `createdAt`, `updatedAt` (ISO strings). Milestone progress = `closedIssueCount / (openIssueCount + closedIssueCount)`.

### Workspaces/{wsId}/Announcements/{announcementId}
`title`, `body`, `createdAt` (Timestamp), `createdByUid`, `createdByName`, `pinned` (bool). Useful for a "Latest updates from the team" card.

### Workspaces/{wsId}/Invitations/{invitationId}
`uid` (invitee GitHub id), `id`, `workspace_id`, `org_name`, `email`, `role`, `invited_by`, `created_at`, `invitation_status` (`pending` …). Not relevant to stakeholders.

### Teams/.../Messages and Calls
Team chat messages (`senderId`, `senderName`, `type`, `text`, `createdAt` Timestamp, `taskId`, `prEvent`, `prNumber` …) and call docs are internal team communication. **Stakeholders should not read them.**

## 3. Existing access model (firestore.rules)
- Every rule resolves the caller to a **GitHub id** via `Users/{auth.uid}.githubId`. Membership lives in `Workspaces.memberUids` / `adminUids` / `Admin Id`.
- Workspace, Members, Teams, Tasks, Activities, Milestones, Announcements are readable only by workspace members.
- Stakeholders sign in with **Google**, so they have **no `Users` doc and no GitHub id**. Under the current rules they cannot read anything. Stakeholder access therefore needs new rules (below).

## 4. Progress formula (reuse exactly, from docs/workspace_progress.md)
```
done   = tasks with state == 'closed'
review = tasks with state == 'in_review'
ratio  = clamp((done + 0.5 × review) / total, 0, 1)
percent = round(ratio × 100)        // 0 and "No tasks yet" when total == 0
label  = "{done} of {total} tasks done"
```
Tasks are gathered from every team: read `Workspaces/{ws}/Teams`, then each team's `Tasks`.

## 5. What a stakeholder should see (one page)
1. **Project header**: `Name`, `Description`, `Avatar Url`, `Organization Name`, `Updated At`.
2. **Development progress**: overall % (formula above), "{done} of {total} tasks done", breakdown To Do / In Progress / In Review / Done, overdue count, milestones with progress and due dates.
3. **Current features**: tasks with `state` `in_progress` or `in_review`, showing title, team name, priority, assignees (login → member name/avatar), `linked_pr` badge (#number, open / merged / closed), due date, last `updated_at`.
4. **People building the project**: workspace `Members` grouped by team (`team_ids`, `team_roles`, team `team lead ids`), with name, avatar, role. No emails.
5. **Latest updates** (optional): pinned/recent `Announcements`.

## 6. Proposed `Stakeholders` collection

```
Stakeholders/{stakeholderId}
  email:                string     // lower-cased Google account email; the identity key
  displayName:          string
  photoUrl:             string
  workspaceIds:         list<string>  // Workspaces doc ids this stakeholder may view (>= 1)
  role:                 string     // "stakeholder" (reserved for future roles such as "client_admin")
  authUid:              string?    // Firebase Auth UID, written by the portal on first Google sign-in
  fcmTokens:            list<string>  // web push tokens (multiple browsers/devices)
  notificationsEnabled: bool       // default true
  active:               bool       // default true; admin can revoke access without deleting
  createdAt:            timestamp
  updatedAt:            timestamp
  lastLoginAt:          timestamp?
  invitedByUid:         string?    // workspace admin who added the stakeholder (future app feature)
```

**Doc id choice.** The admin adds stakeholders by **email** before they have ever signed in, so the doc id cannot be the Firebase UID. Use the lower-cased email as the doc id (`Stakeholders/client@example.com`) **or** an auto-id with an `email` field. Recommended: lower-cased email as doc id, because the lookup becomes a single `get` and duplicates are impossible. On first sign-in the portal links `authUid`.

**Verification flow**
1. Google sign-in → `user.email` (lower-cased) and `user.emailVerified` must be true.
2. Read `Stakeholders/{email}`. Missing, or `active == false`, or `workspaceIds` empty → Unauthorized screen ("This Google account isn't registered as a stakeholder. Ask your project admin to add {email}.").
3. Otherwise update `authUid`, `displayName`, `photoUrl`, `lastLoginAt`.
4. One workspace → go straight to the portal. More than one → show the project-selection modal **once per login**, then the portal. The top-right switcher changes project afterwards without the modal.

## 7. Proposed security rules (add to firestore.rules; do not deploy without the user's OK)

```
function stakeholderEmail() {
  return request.auth.token.email.lower();
}

function isVerifiedStakeholder() {
  return isSignedIn()
      && request.auth.token.email_verified == true
      && exists(/databases/$(database)/documents/Stakeholders/$(stakeholderEmail()));
}

function stakeholderData() {
  return get(/databases/$(database)/documents/Stakeholders/$(stakeholderEmail())).data;
}

function isStakeholderOf(workspaceId) {
  return isVerifiedStakeholder()
      && stakeholderData().get('active', true) == true
      && workspaceId in stakeholderData().get('workspaceIds', []);
}

match /Stakeholders/{stakeholderId} {
  // A stakeholder may read only their own record.
  allow get: if isSignedIn()
      && request.auth.token.email_verified == true
      && stakeholderId == stakeholderEmail();
  allow list: if false;
  // Only self-service fields may change; workspaceIds/active/role are admin-managed
  // (Admin SDK or, later, the app's admin feature).
  allow update: if isSignedIn()
      && request.auth.token.email_verified == true
      && stakeholderId == stakeholderEmail()
      && request.resource.data.diff(resource.data).affectedKeys()
           .hasOnly(['authUid', 'displayName', 'photoUrl', 'fcmTokens',
                     'notificationsEnabled', 'lastLoginAt', 'updatedAt']);
  allow create, delete: if false;
}
```

Read-only stakeholder access, added inside the existing matches (OR-ed with the member checks):

```
match /Workspaces/{workspaceId} {
  allow get: if canReadWorkspace() || isStakeholderOf(workspaceId);
  match /Members/{memberId}      { allow read: if isWorkspaceAdmin(workspaceId) || isWorkspaceMember(workspaceId) || (hasUserProfile() && callerGithubId() == memberId) || isStakeholderOf(workspaceId); }
  match /Milestones/{milestoneId}{ allow read: if isWorkspaceMember(workspaceId) || isStakeholderOf(workspaceId); }
  match /Announcements/{id}      { allow read: if isWorkspaceMember(workspaceId) || isStakeholderOf(workspaceId); }
  match /Teams/{teamId} {
    allow read: if isWorkspaceMember(workspaceId) || isStakeholderOf(workspaceId);
    match /Tasks/{taskId} {
      allow read: if isWorkspaceMember(workspaceId) || isStakeholderOf(workspaceId);
      match /Activities/{activityId} { allow read: if isWorkspaceMember(workspaceId) || isStakeholderOf(workspaceId); }
    }
  }
}
```
Stakeholders never get write access to workspace data, and never read `Messages`, `Calls`, `Invitations`, or `Users`.

**Privacy caveat.** Firestore rules grant whole documents. A stakeholder who can read `Members` docs can technically read the `email` field, and workspace docs include `githubAppInstallation`. Options: (a) accept it for the MVP since stakeholders are trusted clients, or (b) have a Cloud Function mirror a sanitised `Workspaces/{ws}/StakeholderView/summary` doc. Recommend (a) for v1 and record (b) as a follow-up.

**Push notifications.** Web push needs the FCM web VAPID key (Firebase console → Cloud Messaging → Web Push certificates) and `web/firebase-messaging-sw.js`. Stakeholder pushes (e.g. milestone completed, feature moved to review/done) would need a new Cloud Function that reads `Stakeholders.fcmTokens`; that backend work is out of scope for the portal repo and must be agreed with the user.
