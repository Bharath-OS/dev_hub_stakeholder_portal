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

## Rules deployed for the portal

`firestore.rules` in this repo starts from the ruleset that was live on project `devhub-d1367` and adds stakeholder access. Deploying `dev_hub` rules that omit these matches removes portal access again.

Invitee reads match the signed-in Google email:

```
allow get, list: if isWorkspaceAdmin(workspaceId) || isInviteeDoc();

match /{path=**}/Stakeholders/{stakeholderId} {
  allow get, list: if isInviteeDoc();
}
```

The home query must be `collectionGroup('Stakeholders').where('email', isEqualTo: signedInEmail)`. Stored `email` values must be lowercase.

Accept and decline stay limited to `status`, `linkedAuthUid`, and `respondedAt` while the invite is pending. After accept, the invitee may update only `fcmTokens`, `notificationsEnabled`, and `updatedAt`.

Rules cannot search auto-id invite docs, so report reads use a lookup written by the portal:

```
Workspaces/{workspaceId}/StakeholderAccess/{authUid}
  stakeholderId, email, linkedAuthUid
```

The portal writes that doc after accept, and again when an already accepted invite is loaded. Workspace, member, team, task, milestone, and announcement reads are allowed only while that lookup exists and the invite is still `accepted` for the same email and Auth uid. Pending invites cannot read progress. Messages, calls, and invitations stay member-only.

## Indexes

Collection-group queries need:

- `Stakeholders.email` collection-group scope
- `Stakeholders` collection-group composite on `email` and `status`, used when saving an FCM token

Admin create and re-invite stay in the mobile app. The portal never creates invites.
