import 'package:dev_hub_stakeholder_portal/core/error/failures.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/entities/auth_user.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/workspace_invite.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/invite_access.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/repositories/invite_repository.dart';
import 'package:fpdart/fpdart.dart';

class ResolveInviteLink {
  ResolveInviteLink(this._repository);

  final InviteRepository _repository;

  Future<Either<Failure, WorkspaceInvite>> call({
    required AuthUser user,
    required String workspaceId,
    required String inviteId,
    required String inviteToken,
  }) async {
    if (!user.emailVerified) {
      return left(
        const UnauthorizedFailure(
          'Please verify your Google email before continuing.',
        ),
      );
    }

    if (workspaceId.trim().isEmpty ||
        inviteId.trim().isEmpty ||
        inviteToken.trim().isEmpty) {
      return left(
        const ValidationFailure(
          'This invitation link is invalid or has expired.',
        ),
      );
    }

    final result = await _repository.getInvite(
      workspaceId: workspaceId,
      inviteId: inviteId,
    );

    return result.fold(left, (invite) {
      final email = user.email.trim().toLowerCase();
      if (!InviteAccess.tokensMatch(invite.inviteToken, inviteToken)) {
        return left(
          const ValidationFailure(
            'This invitation link is invalid or has expired.',
          ),
        );
      }
      if (invite.email != email) {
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
