import 'package:dev_hub_stakeholder_portal/features/invites/data/models/workspace_invite_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('prefers display name, then email, then uid from invitedBy map', () {
    expect(
      WorkspaceInviteModel.fromFirestore(
        workspaceId: 'ws-1',
        docId: 's1',
        data: {
          'email': 'client@example.com',
          'invitedBy': {
            'displayName': 'Ada Admin',
            'email': 'ada@example.com',
            'firebaseUid': 'uid-ada',
          },
        },
      ).invitedBy,
      'Ada Admin',
    );

    expect(
      WorkspaceInviteModel.fromFirestore(
        workspaceId: 'ws-1',
        docId: 's1',
        data: {
          'email': 'client@example.com',
          'invitedBy': {'email': 'ada@example.com', 'firebaseUid': 'uid-ada'},
        },
      ).invitedBy,
      'ada@example.com',
    );
  });
}
