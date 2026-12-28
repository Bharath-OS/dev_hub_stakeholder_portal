import 'package:dev_hub_stakeholder_portal/core/error/failures.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/invite_status.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/workspace_invite.dart';
import 'package:fpdart/fpdart.dart';

abstract class InviteRepository {
  Future<Either<Failure, List<WorkspaceInvite>>> listForEmail(String email);

  Future<Either<Failure, WorkspaceInvite>> getInvite({
    required String workspaceId,
    required String inviteId,
  });

  Future<Either<Failure, WorkspaceInvite>> respond({
    required String workspaceId,
    required String inviteId,
    required InviteStatus status,
    required String linkedAuthUid,
  });

  Future<Either<Failure, WorkspaceInvite>> ensureReportAccess(
    WorkspaceInvite invite,
  );
}