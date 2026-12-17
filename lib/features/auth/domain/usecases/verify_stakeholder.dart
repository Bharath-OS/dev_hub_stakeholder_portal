import 'package:fpdart/fpdart.dart';
import 'package:dev_hub_stakeholder_portal/core/error/failures.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/entities/auth_user.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/entities/stakeholder.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/repositories/auth_repository.dart';

class VerifyStakeholder {
  VerifyStakeholder(this._repository);

  final AuthRepository _repository;

  Future<Either<Failure, Stakeholder>> call(AuthUser user) async {
    if (!user.emailVerified) {
      return left(
        const UnauthorizedFailure(
          'Please verify your Google email before continuing.',
        ),
      );
    }

    final email = user.email.trim().toLowerCase();
    if (email.isEmpty) {
      return left(const ValidationFailure('A valid email is required.'));
    }

    final normalizedUser = AuthUser(
      uid: user.uid,
      email: email,
      displayName: user.displayName,
      photoUrl: user.photoUrl,
      emailVerified: user.emailVerified,
    );

    final result = await _repository.verifyAndSyncStakeholder(normalizedUser);
    return result.fold(left, (stakeholder) {
      if (!stakeholder.active) {
        return left(
          UnauthorizedFailure(
            'The Google account $email is not registered as an active stakeholder.',
          ),
        );
      }
      if (!stakeholder.hasWorkspaces) {
        return left(
          UnauthorizedFailure(
            'The Google account $email has no projects shared yet.',
          ),
        );
      }
      return right(stakeholder);
    });
  }
}