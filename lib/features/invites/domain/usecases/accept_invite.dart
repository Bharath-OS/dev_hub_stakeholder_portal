import 'package:dev_hub_stakeholder_portal/core/error/failures.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/entities/auth_user.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/invite_status.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/workspace_invite.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/repositories/invite_repository.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/usecases/resolve_invite_link.dart';
import 'package:fpdart/fpdart.dart';

class AcceptInvite {
  AcceptInvite(this._repository) : _resolve = ResolveInviteLink(_repository);

  final InviteRepository _repository;
  final ResolveInviteLink _resolve;

  Future<Either<Failure, WorkspaceInvite>> call({
    required AuthUser user,
    required String workspaceId,
    required String inviteId,
    String? inviteToken,
  }) async {
    if (!user.emailVerified) {
      return left(
        const UnauthorizedFailure(
          'Please verify your Google email before continuing.',
        ),
      );
    }

    final resolved = await _load(
      user: user,
      workspaceId: workspaceId,
      inviteId: inviteId,
      inviteToken: inviteToken,
    );

    return resolved.fold((failure) async => left(failure), (invite) async {
      if (invite.status == InviteStatus.accepted) {
        return _repository.ensureReportAccess(invite);
      }
      if (invite.status != InviteStatus.pending) {
        return left(
          const ValidationFailure('This invitation is no longer pending.'),
        );
      }
      return _repository.respond(
        workspaceId: workspaceId,
        inviteId: inviteId,
        status: InviteStatus.accepted,
        linkedAuthUid: user.uid,
      );
    });
  }

  Future<Either<Failure, WorkspaceInvite>> _load({
    required AuthUser user,
    required String workspaceId,
    required String inviteId,
    String? inviteToken,
  }) async {
    if (inviteToken != null && inviteToken.isNotEmpty) {
      return _resolve(
        user: user,
        workspaceId: workspaceId,
        inviteId: inviteId,
        inviteToken: inviteToken,
      );
    }

    final result = await _repository.getInvite(
      workspaceId: workspaceId,
      inviteId: inviteId,
    );
    return result.fold(left, (invite) {
      if (invite.email != user.email.trim().toLowerCase()) {
        return left(
          UnauthorizedFailure(
            'Switch to ${invite.email} to respond to this invitation.',
          ),
        );
      }
      return right(invite);
    });
  }
}
