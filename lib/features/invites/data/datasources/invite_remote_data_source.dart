import 'package:dev_hub_stakeholder_portal/features/invites/data/models/workspace_invite_model.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/invite_status.dart';

abstract class InviteRemoteDataSource {
  Future<List<WorkspaceInviteModel>> listForEmail(String email);

  Future<WorkspaceInviteModel?> getInvite({
    required String workspaceId,
    required String inviteId,
  });

  Future<WorkspaceInviteModel> respond({
    required String workspaceId,
    required String inviteId,
    required InviteStatus status,
    required String linkedAuthUid,
  });

  Future<void> ensureReportAccess(WorkspaceInviteModel invite);
}