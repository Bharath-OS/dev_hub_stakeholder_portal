import 'package:dev_hub_stakeholder_portal/features/invites/data/models/workspace_invite_model.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/invite_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses workspace stakeholder invite fields', () {
    final invite = WorkspaceInviteModel.fromFirestore(
      workspaceId: 'ws-1',
      docId: 'client@example.com',
      data: {
        'email': 'Client@Example.com',
        'inviteToken': 'abc',
        'status': 'pending',
        'invitedBy': 'admin-1',
        'linkedAuthUid': null,
      },
      workspaceName: 'Acme Portal',
    );

    expect(invite.email, 'client@example.com');
    expect(invite.status, InviteStatus.pending);
    expect(invite.inviteToken, 'abc');
    expect(invite.workspaceName, 'Acme Portal');
  });

  test('unknown status maps to pending so access stays closed', () {
    final invite = WorkspaceInviteModel.fromFirestore(
      workspaceId: 'ws-1',
      docId: 'client@example.com',
      data: {'email': 'client@example.com', 'status': 'mystery'},
      workspaceName: 'Acme',
    );
    expect(invite.status, InviteStatus.pending);
  });
}