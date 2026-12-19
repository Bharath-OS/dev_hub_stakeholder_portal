import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/invite_status.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/workspace_invite.dart';

class InviteAccess {
  InviteAccess._();

  static bool canReadProgress({
    required WorkspaceInvite invite,
    required String signedInEmail,
  }) {
    return invite.status == InviteStatus.accepted &&
        invite.email == signedInEmail.trim().toLowerCase();
  }

  static List<String> acceptedWorkspaceIds(List<WorkspaceInvite> invites) {
    return invites
        .where((invite) => invite.status == InviteStatus.accepted)
        .map((invite) => invite.workspaceId)
        .toList();
  }

  static List<WorkspaceInvite> pendingInvites(List<WorkspaceInvite> invites) {
    return invites
        .where((invite) => invite.status == InviteStatus.pending)
        .toList();
  }
}