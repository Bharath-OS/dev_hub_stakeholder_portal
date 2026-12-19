# Stakeholder invitation rules (portal contract)

This replaces the root `Stakeholders/{email}` access model. The mobile app creates invites and Cloud Functions send email. This portal only reads invites, records accept/decline, and opens a project report after `status == accepted`.

## Document path

Use the lowercased invite email as the document id so security rules can look up the caller without a query:

```
Workspaces/{workspaceId}/Stakeholders/{lowercaseEmail}
```

| Field | Type | Notes |
|---|---|---|
| `email` | string | lowercased Google email; must match the doc id |
| `inviteToken` | string | unguessable token included in the email link |
| `status` | string | `pending` \| `accepted` \| `rejected` |
| `invitedBy` | string | admin uid or GitHub id, written by the mobile app |
| `invitedAt` | timestamp | |
| `respondedAt` | timestamp? | set by the portal on accept or decline |
| `linkedAuthUid` | string? | set by the portal on accept |
| `fcmTokens` | list<string> | optional; portal writes after accept |
| `notificationsEnabled` | bool | optional |

Re-invite a rejected stakeholder by setting `status` back to `pending`, rotating `inviteToken`, and resending email. Do not create a second doc for the same email in the same workspace.

## Invite link

```
https://devhub-stakeholders.web.app/invite?workspaceId={workspaceId}&inviteId={lowercaseEmail}&inviteToken={inviteToken}
```

## Access

- Pending or rejected: the invitee may read their own invite doc and the workspace display fields (`Name`, `Avatar Url`) so the invite screen can show the project name. They must not read tasks, members, milestones, announcements, or progress.
- Accepted: read-only access to that workspace’s stakeholder report data.
- The signed-in Google email must match `email`. A different account cannot accept or decline.

## Proposed rules

Add these alongside the existing member rules. Do not deploy without review.

```
function stakeholderEmail() {
  return request.auth.token.email.lower();
}

function invitePath(workspaceId) {
  return /databases/$(database)/documents/Workspaces/$(workspaceId)/Stakeholders/$(stakeholderEmail());
}

function hasInvite(workspaceId) {
  return request.auth != null
      && request.auth.token.email_verified == true
      && exists(invitePath(workspaceId));
}

function inviteData(workspaceId) {
  return get(invitePath(workspaceId)).data;
}

function isAcceptedStakeholder(workspaceId) {
  return hasInvite(workspaceId)
      && inviteData(workspaceId).status == 'accepted'
      && inviteData(workspaceId).email == stakeholderEmail();
}

function isInvitee(workspaceId) {
  return hasInvite(workspaceId)
      && inviteData(workspaceId).email == stakeholderEmail();
}

match /Workspaces/{workspaceId} {
  allow get: if canReadWorkspace()
      || isAcceptedStakeholder(workspaceId)
      || isInvitee(workspaceId);

  match /Stakeholders/{inviteId} {
    allow get: if request.auth != null
        && request.auth.token.email_verified == true
        && inviteId == stakeholderEmail();
    allow list: if request.auth != null
        && request.auth.token.email_verified == true
        && resource.data.email == stakeholderEmail();
    // Portal may only move a pending invite to accepted or rejected.
    allow update: if request.auth != null
        && request.auth.token.email_verified == true
        && inviteId == stakeholderEmail()
        && resource.data.status == 'pending'
        && request.resource.data.email == resource.data.email
        && request.resource.data.inviteToken == resource.data.inviteToken
        && request.resource.data.status in ['accepted', 'rejected']
        && request.resource.data.diff(resource.data).affectedKeys()
             .hasOnly(['status', 'respondedAt', 'linkedAuthUid', 'updatedAt']);
    // Token and preference updates after accept.
    allow update: if isAcceptedStakeholder(workspaceId)
        && inviteId == stakeholderEmail()
        && request.resource.data.diff(resource.data).affectedKeys()
             .hasOnly(['fcmTokens', 'notificationsEnabled', 'updatedAt']);
    allow create, delete: if false; // mobile admin / Cloud Functions use Admin SDK or member rules
  }

  match /Members/{memberId} {
    allow read: if isWorkspaceMember(workspaceId) || isAcceptedStakeholder(workspaceId);
  }
  match /Milestones/{milestoneId} {
    allow read: if isWorkspaceMember(workspaceId) || isAcceptedStakeholder(workspaceId);
  }
  match /Announcements/{id} {
    allow read: if isWorkspaceMember(workspaceId) || isAcceptedStakeholder(workspaceId);
  }
  match /Teams/{teamId} {
    allow read: if isWorkspaceMember(workspaceId) || isAcceptedStakeholder(workspaceId);
    match /Tasks/{taskId} {
      allow read: if isWorkspaceMember(workspaceId) || isAcceptedStakeholder(workspaceId);
    }
  }
}

// Home screen lists invites for the signed-in email.
match /{path=**}/Stakeholders/{inviteId} {
  allow read: if request.auth != null
      && request.auth.token.email_verified == true
      && resource.data.email == stakeholderEmail();
}
```

Create a collection-group index on `Stakeholders`: `email` ascending, and a composite index on `email` + `status` for notification token writes.

Admin create/re-invite stays in the mobile app. The portal never creates invites.
