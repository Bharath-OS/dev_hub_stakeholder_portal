import 'package:fpdart/fpdart.dart';
import 'package:dev_hub_stakeholder_portal/core/error/failures.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/entities/auth_user.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/entities/stakeholder.dart';

abstract class AuthRepository {
  Stream<AuthUser?> authStateChanges();

  AuthUser? get currentUser;

  Future<Either<Failure, AuthUser>> signInWithGoogle();

  Future<Either<Failure, void>> signOut();

  Future<Either<Failure, Stakeholder>> verifyAndSyncStakeholder(AuthUser user);
}