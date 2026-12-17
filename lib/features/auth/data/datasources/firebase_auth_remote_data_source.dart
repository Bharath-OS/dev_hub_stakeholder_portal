import 'package:dev_hub_stakeholder_portal/core/error/failures.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/entities/auth_user.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirebaseAuthRemoteDataSource implements AuthRemoteDataSource {
  FirebaseAuthRemoteDataSource(this._auth);

  final FirebaseAuth _auth;

  AuthUser? _mapUser(User? user) {
    if (user == null) return null;
    final email = user.email?.toLowerCase() ?? '';
    return AuthUser(
      uid: user.uid,
      email: email,
      displayName: user.displayName ?? '',
      photoUrl: user.photoURL ?? '',
      emailVerified: user.emailVerified,
    );
  }

  @override
  Stream<AuthUser?> authStateChanges() =>
      _auth.authStateChanges().map(_mapUser);

  @override
  AuthUser? get currentUser => _mapUser(_auth.currentUser);

  @override
  Future<AuthUser> signInWithGoogle() async {
    try {
      final provider = GoogleAuthProvider();
      final credential = await _auth.signInWithPopup(provider);
      final user = _mapUser(credential.user);
      if (user == null) {
        throw const AuthFailure('Sign-in completed without a user.');
      }
      return user;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'popup-closed-by-user' || e.code == 'cancelled-popup-request') {
        throw const AuthFailure('Sign-in was cancelled. Please try again.');
      }
      throw AuthFailure(e.message ?? 'Google sign-in failed.');
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();
}