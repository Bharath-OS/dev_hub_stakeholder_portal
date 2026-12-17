import 'package:dev_hub_stakeholder_portal/core/error/failures.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/data/datasources/stakeholders_remote_data_source.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/entities/auth_user.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/entities/stakeholder.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/repositories/auth_repository.dart';
import 'package:fpdart/fpdart.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required this._authRemote,
    required this._stakeholdersRemote,
  });

  final AuthRemoteDataSource _authRemote;
  final StakeholdersRemoteDataSource _stakeholdersRemote;

  @override
  Stream<AuthUser?> authStateChanges() => _authRemote.authStateChanges();

  @override
  AuthUser? get currentUser => _authRemote.currentUser;

  @override
  Future<Either<Failure, AuthUser>> signInWithGoogle() async {
    try {
      final user = await _authRemote.signInWithGoogle();
      return right(user);
    } on Failure catch (failure) {
      return left(failure);
    } catch (e) {
      return left(AuthFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> signOut() async {
    try {
      await _authRemote.signOut();
      return right(null);
    } catch (e) {
      return left(AuthFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Stakeholder>> verifyAndSyncStakeholder(
    AuthUser user,
  ) async {
    try {
      final stakeholder = await _stakeholdersRemote.getByEmail(user.email);
      if (stakeholder == null) {
        return left(
          UnauthorizedFailure(
            "The Google account ${user.email} isn't registered as a stakeholder.",
          ),
        );
      }

      await _stakeholdersRemote.syncAfterLogin(email: user.email, user: user);
      return right(stakeholder);
    } on Failure catch (failure) {
      return left(failure);
    } catch (e) {
      return left(ServerFailure(e.toString()));
    }
  }
}