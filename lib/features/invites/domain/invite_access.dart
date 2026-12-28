import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/invite_status.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/workspace_invite.dart';

class InviteAccess {
  InviteAccess._();

  static bool canReadProgress({
    required WorkspaceInvite invite,
    required String signedInEmail,
    String? signedInUid,
  }) {
    if (invite.status != InviteStatus.accepted) return false;
    if (invite.email != signedInEmail.trim().toLowerCase()) return false;
    final linked = invite.linkedAuthUid;
    if (signedInUid == null || signedInUid.isEmpty) return false;
    if (linked == null || linked.isEmpty) return false;
    return linked == signedInUid;
  }

  static List<String> acceptedWorkspaceIds(
    List<WorkspaceInvite> invites, {
    required String signedInEmail,
    String? signedInUid,
  }) {
    return invites
        .where(
          (invite) => canReadProgress(
            invite: invite,
            signedInEmail: signedInEmail,
            signedInUid: signedInUid,
          ),
        )
        .map((invite) => invite.workspaceId)
        .toSet()
        .toList();
  }

  static List<WorkspaceInvite> pendingInvites(List<WorkspaceInvite> invites) {
    return invites
        .where((invite) => invite.status == InviteStatus.pending)
        .toList();
  }

  static bool tokensMatch(String expected, String actual) {
    if (expected.isEmpty || actual.isEmpty) return false;
    if (expected.length != actual.length) return false;
    var diff = 0;
    for (var i = 0; i < expected.length; i++) {
      diff |= expected.codeUnitAt(i) ^ actual.codeUnitAt(i);
    }
    return diff == 0;
  }
}
