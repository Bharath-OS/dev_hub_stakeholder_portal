# Stakeholder invitation contract (portal)

The mobile app creates invites. Cloud Functions only send email. This portal loads the invite, checks the token and Google email, records accept or decline, and opens a project report only after `status == accepted`.

Source of truth for the backend contract: `dev_hub` PR #29 (`firestore.rules`, `functions/stakeholder_invites.py`).

## Document path

Document id is the auto-generated stakeholder id. It is not the email.

```
Workspaces/{workspaceId}/Stakeholders/{stakeholderId}
```

| Field | Type | Portal use |
|---|---|---|
| `email` | string | Must equal the signed-in Google email, lowercased |
| `status` | string | `pending` \| `accepted` \| `rejected` |
| `inviteToken` | string | Must equal the `token` query parameter on the email link |
| `workspaceName` | string | Display name on the invite screen |
| `invitedBy` | map | Includes `firebaseUid`; display only |
| `invitedAt` | timestamp | Display only |
| `linkedAuthUid` | string? | Set by the portal on accept |
| `respondedAt` | timestamp? | Set by the portal on accept or decline |
| `lastNotifiedAt` | timestamp? | Mobile/admin resend; not written by the portal |

## Invite link

```
https://devhub-stakeholders.web.app/invite?workspaceId={workspaceId}&inviteId={stakeholderId}&token={inviteToken}
```

The portal loads `Workspaces/{workspaceId}/Stakeholders/{inviteId}` with a client `get`, then checks the token before showing the workspace name.

## Portal checks

1. Parse `workspaceId`, `inviteId`, and `token`.
2. Load the invite document by that path.
3. Require `token` to match `inviteToken`.
4. Require Google sign-in, preserving the return URL.
5. Require the signed-in Google email, lowercased, to equal `email`. A different account is told to switch to the invited email.
6. Show Accept and Decline only while `status == pending`.
7. On accept, update only `status`, `linkedAuthUid`, and `respondedAt`. On decline, update only `status` and `respondedAt`.
8. Grant report access only when `status == accepted` and the signed-in email matches. After accept, also require `linkedAuthUid == auth.uid` when that field is set.
9. Home lists accepted workspaces for the signed-in user. Signing in alone does not grant access.

Home can accept or decline a pending invite that was already listed for the signed-in email. The email link still requires the token.

## Current rules on `dev_hub` PR #29

Invitee self-response is allowed when the Auth email matches, the doc is pending, and the update touches only `status`, `linkedAuthUid`, and `respondedAt`. Immutable fields are `email`, `inviteToken`, `workspaceName`, `invitedBy`, and `invitedAt`.

Invitee reads are not allowed yet:

```
allow read, list: if isWorkspaceAdmin(workspaceId);
```

The portal loads invites with a client `get` and a collection-group query on `email`. Both fail for an invitee until rules allow those reads. Workspace, team, task, milestone, and announcement reads are still member-only, so an accepted stakeholder cannot load the report until those reads are granted too.

FCM fields (`fcmTokens`, `notificationsEnabled`) are outside the invitee update allowlist. Token writes after accept will be denied until rules allow them.

## Rules the portal needs

Stakeholder docs use auto ids, so rules cannot look up an invite by `Stakeholders/{auth.uid}` or `Stakeholders/{email}`. Invitee access has to match `resource.data.email` (and, after accept, `linkedAuthUid`).

```
function stakeholderEmail() {
  return request.auth.token.email.lower();
}

function isInvitee() {
  return request.auth != null
      && request.auth.token.email != null
      && resource.data.email == stakeholderEmail();
}

match /Workspaces/{workspaceId}/Stakeholders/{stakeholderId} {
  allow get, list: if isWorkspaceAdmin(workspaceId) || isInvitee();
}

match /{path=**}/Stakeholders/{stakeholderId} {
  allow read: if isInvitee();
}
```

Accepted report reads still need `Workspaces`, `Members`, `Milestones`, `Announcements`, `Teams`, and `Tasks` reads for a caller who has an accepted stakeholder doc on that workspace. Those grants are not in PR #29 today.

Create a collection-group index on `Stakeholders.email`.

Admin create and re-invite stay in the mobile app. The portal never creates invites.
