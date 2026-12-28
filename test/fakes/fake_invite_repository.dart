import 'package:dev_hub_stakeholder_portal/core/error/failures.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/invite_status.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/workspace_invite.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/repositories/invite_repository.dart';
import 'package:fpdart/fpdart.dart';

class FakeInviteRepository implements InviteRepository {
  FakeInviteRepository({List<WorkspaceInvite>? invites})
      : invites = List.of(invites ?? const []);

  final List<WorkspaceInvite> invites;

  @override
  Future<Either<Failure, List<WorkspaceInvite>>> listForEmail(String email) async {
    final normalized = email.trim().toLowerCase();
    return right(
      invites.where((invite) => invite.email == normalized).toList(),
    );
  }

  @override
  Future<Either<Failure, WorkspaceInvite>> getInvite({
    required String workspaceId,
    required String inviteId,
  }) async {
    for (final invite in invites) {
      if (invite.workspaceId == workspaceId && invite.id == inviteId) {
        return right(invite);
      }
    }
    return left(const NotFoundFailure('Invitation not found'));
  }

  @override
  Future<Either<Failure, WorkspaceInvite>> respond({
    required String workspaceId,
    required String inviteId,
    required InviteStatus status,
    required String linkedAuthUid,
  }) async {
    final index = invites.indexWhere(
      (invite) => invite.workspaceId == workspaceId && invite.id == inviteId,
    );
    if (index < 0) {
      return left(const NotFoundFailure('Invitation not found'));
    }
    final current = invites[index];
    if (current.status != InviteStatus.pending) {
      return left(const ValidationFailure('This invitation is no longer pending.'));
    }
    final updated = current.copyWith(
      status: status,
      linkedAuthUid: status == InviteStatus.accepted ? linkedAuthUid : null,
    );
    invites[index] = updated;
    return right(updated);
  }

  @override
  Future<Either<Failure, WorkspaceInvite>> ensureReportAccess(
    WorkspaceInvite invite,
  ) async {
    return right(invite);
  }
}