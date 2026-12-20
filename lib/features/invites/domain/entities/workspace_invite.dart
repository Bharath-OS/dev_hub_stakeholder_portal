import 'package:equatable/equatable.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/invite_status.dart';

class WorkspaceInvite extends Equatable {
  const WorkspaceInvite({
    required this.id,
    required this.workspaceId,
    required this.workspaceName,
    required this.email,
    required this.inviteToken,
    required this.status,
    required this.invitedBy,
    this.linkedAuthUid,
  });

  final String id;
  final String workspaceId;
  final String workspaceName;
  final String email;
  final String inviteToken;
  final InviteStatus status;
  final String invitedBy;
  final String? linkedAuthUid;

  WorkspaceInvite copyWith({
    InviteStatus? status,
    String? linkedAuthUid,
    String? workspaceName,
  }) {
    return WorkspaceInvite(
      id: id,
      workspaceId: workspaceId,
      workspaceName: workspaceName ?? this.workspaceName,
      email: email,
      inviteToken: inviteToken,
      status: status ?? this.status,
      invitedBy: invitedBy,
      linkedAuthUid: linkedAuthUid ?? this.linkedAuthUid,
    );
  }

  @override
  List<Object?> get props => [
        id,
        workspaceId,
        workspaceName,
        email,
        inviteToken,
        status,
        invitedBy,
        linkedAuthUid,
      ];
}