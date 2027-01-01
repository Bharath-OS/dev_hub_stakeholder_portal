import 'package:dev_hub_stakeholder_portal/core/error/failures.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/data/datasources/google_sign_in_errors.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/entities/auth_user.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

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
    final provider = GoogleAuthProvider();

    if (kIsWeb) {
      try {
        final redirect = await _auth.getRedirectResult();
        final redirectedUser = _mapUser(redirect.user);
        if (redirectedUser != null) {
          return redirectedUser;
        }
      } on FirebaseAuthException catch (e) {
        throw GoogleSignInErrors.failureForCode(e.code, message: e.message);
      }
    }

    try {
      final credential = await _auth.signInWithPopup(provider);
      final user = _mapUser(credential.user);
      if (user == null) {
        throw const AuthFailure('Sign-in completed without a user.');
      }
      return user;
    } on FirebaseAuthException catch (e) {
      if (GoogleSignInErrors.isUserCancellation(e.code)) {
        throw GoogleSignInErrors.failureForCode(e.code, message: e.message);
      }
      if (kIsWeb && GoogleSignInErrors.shouldFallbackToRedirect(e.code)) {
        await _auth.signInWithRedirect(provider);
        throw const AuthFailure(
          'Continuing sign-in in this browser window. Finish Google sign-in, then return here.',
        );
      }
      throw GoogleSignInErrors.failureForCode(e.code, message: e.message);
    } on AuthFailure {
      rethrow;
    } catch (e) {
      // COOP / popup transport failures often arrive as non-Firebase errors.
      final text = e.toString().toLowerCase();
      if (text.contains('popup') && text.contains('closed')) {
        throw const AuthFailure(GoogleSignInErrors.cancelledMessage);
      }
      if (kIsWeb &&
          (text.contains('cross-origin-opener-policy') ||
              text.contains('window.closed') ||
              text.contains('popup'))) {
        await _auth.signInWithRedirect(provider);
        throw const AuthFailure(
          'Continuing sign-in in this browser window. Finish Google sign-in, then return here.',
        );
      }
      throw AuthFailure(e.toString());
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();
}
