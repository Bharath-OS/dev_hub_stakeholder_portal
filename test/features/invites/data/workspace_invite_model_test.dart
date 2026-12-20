import 'package:dev_hub_stakeholder_portal/features/invites/data/models/workspace_invite_model.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/invite_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses workspace stakeholder invite fields', () {
    final invite = WorkspaceInviteModel.fromFirestore(
      workspaceId: 'ws-1',
      docId: 'stakeholder-1',
      data: {
        'email': 'Client@Example.com',
        'inviteToken': 'abc',
        'status': 'pending',
        'workspaceName': 'Acme Portal',
        'invitedBy': {'firebaseUid': 'admin-uid', 'displayName': 'Ada'},
        'linkedAuthUid': null,
      },
    );

    expect(invite.id, 'stakeholder-1');
    expect(invite.email, 'client@example.com');
    expect(invite.status, InviteStatus.pending);
    expect(invite.inviteToken, 'abc');
    expect(invite.workspaceName, 'Acme Portal');
    expect(invite.invitedBy, 'Ada');
  });

  test('unknown status does not stay pending', () {
    final invite = WorkspaceInviteModel.fromFirestore(
      workspaceId: 'ws-1',
      docId: 'stakeholder-1',
      data: {'email': 'client@example.com', 'status': 'mystery'},
    );
    expect(invite.status, InviteStatus.rejected);
  });
}
