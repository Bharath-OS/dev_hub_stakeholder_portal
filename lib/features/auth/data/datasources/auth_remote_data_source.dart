import 'package:dev_hub_stakeholder_portal/features/auth/domain/entities/auth_user.dart';

abstract class AuthRemoteDataSource {
  Stream<AuthUser?> authStateChanges();

  AuthUser? get currentUser;

  Future<AuthUser> signInWithGoogle();

  Future<void> signOut();
}