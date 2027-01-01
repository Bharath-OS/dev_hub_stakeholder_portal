import 'package:dev_hub_stakeholder_portal/core/constants/app_copy.dart';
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
    String? workspaceName,
  }) {
    return WorkspaceInviteModel(
      id: docId,
      workspaceId: workspaceId,
      workspaceName:
          data['workspaceName'] as String? ??
          workspaceName ??
          AppCopy.projectFallback,
      email: (data['email'] as String? ?? '').trim().toLowerCase(),
      inviteToken: data['inviteToken'] as String? ?? '',
      status: parseInviteStatus(data['status'] as String?),
      invitedBy: _invitedByLabel(data['invitedBy']),
      linkedAuthUid: data['linkedAuthUid'] as String?,
    );
  }

  static String _invitedByLabel(dynamic raw) {
    if (raw is String) return raw.trim();
    if (raw is Map) {
      final candidates = [
        raw['displayName'],
        raw['name'],
        raw['email'],
        raw['firebaseUid'],
        raw['uid'],
      ];
      for (final candidate in candidates) {
        final value = candidate?.toString().trim() ?? '';
        if (value.isNotEmpty) return value;
      }
    }
    return '';
  }
}
