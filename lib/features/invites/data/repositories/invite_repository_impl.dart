import 'package:dev_hub_stakeholder_portal/core/error/failures.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/data/datasources/invite_remote_data_source.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/data/models/workspace_invite_model.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/invite_status.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/workspace_invite.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/repositories/invite_repository.dart';
import 'package:fpdart/fpdart.dart';

class InviteRepositoryImpl implements InviteRepository {
  InviteRepositoryImpl(this._remote);

  final InviteRemoteDataSource _remote;

  @override
  Future<Either<Failure, List<WorkspaceInvite>>> listForEmail(
    String email,
  ) async {
    try {
      final invites = await _remote.listForEmail(email.trim().toLowerCase());
      return right(invites);
    } catch (e) {
      return left(_mapError(e));
    }
  }

  @override
  Future<Either<Failure, WorkspaceInvite>> getInvite({
    required String workspaceId,
    required String inviteId,
  }) async {
    try {
      final invite = await _remote.getInvite(
        workspaceId: workspaceId,
        inviteId: inviteId,
      );
      if (invite == null) {
        return left(const NotFoundFailure('Invitation not found'));
      }
      return right(invite);
    } catch (e) {
      return left(_mapError(e));
    }
  }

  @override
  Future<Either<Failure, WorkspaceInvite>> respond({
    required String workspaceId,
    required String inviteId,
    required InviteStatus status,
    required String linkedAuthUid,
  }) async {
    try {
      final invite = await _remote.respond(
        workspaceId: workspaceId,
        inviteId: inviteId,
        status: status,
        linkedAuthUid: linkedAuthUid,
      );
      return right(invite);
    } catch (e) {
      return left(_mapError(e, responding: true));
    }
  }

  @override
  Future<Either<Failure, WorkspaceInvite>> ensureReportAccess(
    WorkspaceInvite invite,
  ) async {
    try {
      await _remote.ensureReportAccess(
        WorkspaceInviteModel(
          id: invite.id,
          workspaceId: invite.workspaceId,
          workspaceName: invite.workspaceName,
          email: invite.email,
          inviteToken: invite.inviteToken,
          status: invite.status,
          invitedBy: invite.invitedBy,
          linkedAuthUid: invite.linkedAuthUid,
        ),
      );
      return right(invite);
    } catch (e) {
      return left(_mapError(e, responding: true));
    }
  }

  Failure _mapError(Object error, {bool responding = false}) {
    final message = error.toString();
    if (message.contains('permission-denied')) {
      return UnauthorizedFailure(
        responding
            ? 'This invitation could not be updated. Sign in with the invited Google account and try again.'
            : 'This invitation could not be loaded. Sign in with the invited Google account, or ask the project admin to confirm the invite.',
      );
    }
    return ServerFailure(message);
  }
}
