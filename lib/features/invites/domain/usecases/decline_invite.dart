import 'package:dev_hub_stakeholder_portal/core/error/failures.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/entities/auth_user.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/invite_status.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/workspace_invite.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/repositories/invite_repository.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/usecases/resolve_invite_link.dart';
import 'package:fpdart/fpdart.dart';

class DeclineInvite {
  DeclineInvite(this._repository) : _resolve = ResolveInviteLink(_repository);

  final InviteRepository _repository;
  final ResolveInviteLink _resolve;

  Future<Either<Failure, WorkspaceInvite>> call({
    required AuthUser user,
    required String workspaceId,
    required String inviteId,
    String? inviteToken,
  }) async {
    final resolved = inviteToken != null && inviteToken.isNotEmpty
        ? await _resolve(
            user: user,
            workspaceId: workspaceId,
            inviteId: inviteId,
            inviteToken: inviteToken,
          )
        : await _repository.getInvite(
            workspaceId: workspaceId,
            inviteId: inviteId,
          );

    return resolved.fold(
      (failure) async => left(failure),
      (invite) async {
        if (invite.email != user.email.trim().toLowerCase()) {
          return left(
            UnauthorizedFailure(
              'This invitation was sent to ${invite.email}. Sign in with that Google account.',
            ),
          );
        }
        if (invite.status != InviteStatus.pending) {
          return left(
            const ValidationFailure('This invitation is no longer pending.'),
          );
        }
        return _repository.respond(
          workspaceId: workspaceId,
          inviteId: inviteId,
          status: InviteStatus.rejected,
          linkedAuthUid: user.uid,
        );
      },
    );
  }
}