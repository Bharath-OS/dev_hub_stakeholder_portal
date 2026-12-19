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
    final resolved = await _load(
      user: user,
      workspaceId: workspaceId,
      inviteId: inviteId,
      inviteToken: inviteToken,
    );

    return resolved.fold(
      (failure) async => left(failure),
      (invite) async {
        if (invite.status == InviteStatus.accepted) {
          return right(invite);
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
      },
    );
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
            'This invitation was sent to ${invite.email}. Sign in with that Google account.',
          ),
        );
      }
      return right(invite);
    });
  }
}