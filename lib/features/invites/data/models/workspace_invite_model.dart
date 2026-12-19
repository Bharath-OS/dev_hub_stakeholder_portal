import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/invite_status.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/workspace_invite.dart';

class WorkspaceInviteModel extends WorkspaceInvite {
  const WorkspaceInviteModel({
    required super.id,
    required super.workspaceId,
    required super.workspaceName,
    required super.email,
    required super.inviteToken,
    required super.status,
    required super.invitedBy,
    super.linkedAuthUid,
  });

  factory WorkspaceInviteModel.fromFirestore({
    required String workspaceId,
    required String docId,
    required Map<String, dynamic> data,
    required String workspaceName,
  }) {
    return WorkspaceInviteModel(
      id: docId,
      workspaceId: workspaceId,
      workspaceName: workspaceName,
      email: (data['email'] as String? ?? docId).trim().toLowerCase(),
      inviteToken: data['inviteToken'] as String? ?? '',
      status: parseInviteStatus(data['status'] as String?),
      invitedBy: data['invitedBy'] as String? ?? '',
      linkedAuthUid: data['linkedAuthUid'] as String?,
    );
  }
}