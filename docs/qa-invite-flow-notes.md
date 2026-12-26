# QA invite-flow follow-ups

Notes from the live stakeholder invite QA pass. These are product and infra notes that stay outside the portal code change where the contract forbids a fix.

## Pre-auth invite details (Major #1)

Opening `/invite?...` while signed out correctly redirects to:

```
/login?redirect=/invite?workspaceId=...&inviteId=...&token=...
```

The login screen now shows invite-aware copy from that redirect path.

It still cannot show the **workspace name** or **inviter** before Google sign-in.

### Why

`Workspaces/{workspaceId}/Stakeholders/{id}` reads require `isInviteeDoc()`:

- signed in
- verified email
- `resource.data.email == request.auth.token.email.lower()`

Unauthenticated clients get permission denied on `get`, so the portal cannot safely load `workspaceName` / `invitedBy` for the login card without a rules or contract change.

### Contract options (not done here)

Any of these would need explicit approval and a coordinated `dev_hub` rules change:

1. Allow unauthenticated `get` of a pending invite when `inviteToken` matches a query parameter, limited to `workspaceName` / `invitedBy` fields.
2. Store a public invite preview document keyed by token.
3. Put a non-sensitive display name in the emailed link itself.

Until then, login keeps generic invite copy: “Sign in with the email that received the invite to view it.”

## Firebase Auth branding / init.json (Minor #7)

Observed on the live site and left as infra notes:

- The Google account chooser shows the Firebase Auth domain `devhub-d1367.firebaseapp.com`.
- `GET https://devhub-d1367.firebaseapp.com/__/firebase/init.json` returns 404.

These are Firebase project / Hosting Auth domain branding settings, not portal app bugs. Changing them means Auth domain customization or Firebase Hosting auth handler setup in the Firebase console for `devhub-d1367`.

## COOP `window.closed` console noise (Minor #6)

Cross-Origin-Opener-Policy warnings from `firebase-auth` during popup sign-in are expected in some browsers. The portal now:

- maps `popup-closed-by-user` / `cancelled-popup-request` to a retryable error
- falls back to `signInWithRedirect` when the popup is blocked or COOP-like popup transport fails

The console messages themselves are left alone.
