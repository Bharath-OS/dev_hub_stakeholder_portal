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
      for (final invite in invites) {
        if (invite.status != InviteStatus.accepted) continue;
        try {
          await _remote.ensureReportAccess(invite);
        } catch (e) {
          return left(_mapError(e, responding: true));
        }
      }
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
    final code = _errorCode(error);
    final message = error.toString();

    if (_isPermissionDenied(code, message)) {
      return UnauthorizedFailure(
        responding
            ? 'This invitation could not be updated. Sign in with the invited Google account and try again.'
            : 'This invitation could not be loaded. Sign in with the invited Google account, or ask the project admin to confirm the invite.',
      );
    }

    if (_isNotFound(code, message)) {
      return const NotFoundFailure('Invitation not found');
    }

    return ServerFailure(message);
  }

  String? _errorCode(Object error) {
    try {
      final code = (error as dynamic).code;
      if (code is String && code.isNotEmpty) {
        return code;
      }
    } catch (_) {
      // Some thrown objects do not expose a Firebase-style code field.
    }
    return null;
  }

  bool _isPermissionDenied(String? code, String message) {
    if (code == 'permission-denied') return true;
    return message.contains('permission-denied');
  }

  bool _isNotFound(String? code, String message) {
    if (code == 'not-found') return true;
    return message.contains('not-found') ||
        message.contains('[cloud_firestore/not-found]');
  }
}
