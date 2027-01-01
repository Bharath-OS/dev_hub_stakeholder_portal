import 'package:dev_hub_stakeholder_portal/features/auth/domain/entities/auth_user.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/providers/session_notifier.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/invite_status.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/workspace_invite.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('accepted workspace ids exclude pending and rejected invites', () {
    const session = SessionState(
      isBootstrapped: true,
      authUser: AuthUser(
        uid: 'uid-1',
        email: 'client@example.com',
        displayName: 'Client',
        photoUrl: '',
        emailVerified: true,
      ),
      invites: [
        WorkspaceInvite(
          id: 'stakeholder-1',
          workspaceId: 'ws-1',
          workspaceName: 'Acme',
          email: 'client@example.com',
          inviteToken: 't1',
          status: InviteStatus.accepted,
          invitedBy: 'admin',
          linkedAuthUid: 'uid-1',
        ),
        WorkspaceInvite(
          id: 'stakeholder-2',
          workspaceId: 'ws-2',
          workspaceName: 'Beta',
          email: 'client@example.com',
          inviteToken: 't2',
          status: InviteStatus.pending,
          invitedBy: 'admin',
        ),
      ],
      invitesLoaded: true,
      selectedWorkspaceId: 'ws-1',
      isSigningIn: false,
      errorMessage: null,
    );

    expect(session.acceptedWorkspaceIds, ['ws-1']);
    expect(session.hasAccepted('ws-2'), isFalse);
    expect(session.pendingInvites.single.workspaceId, 'ws-2');
  });
}
