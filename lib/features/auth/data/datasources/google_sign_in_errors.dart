import 'package:dev_hub_stakeholder_portal/core/error/failures.dart';

class GoogleSignInErrors {
  GoogleSignInErrors._();

  static const cancelledMessage =
      'Sign-in was cancelled. You can try again when you are ready.';

  static bool isUserCancellation(String? code) {
    final normalized = _normalize(code);
    return normalized == 'popup-closed-by-user' ||
        normalized == 'cancelled-popup-request';
  }

  static bool shouldFallbackToRedirect(String? code) {
    final normalized = _normalize(code);
    return normalized == 'popup-blocked' ||
        normalized == 'operation-not-supported-in-this-environment';
  }

  static AuthFailure failureForCode(String? code, {String? message}) {
    if (isUserCancellation(code)) {
      return const AuthFailure(cancelledMessage);
    }
    return AuthFailure(message ?? 'Google sign-in failed.');
  }

  static String _normalize(String? code) {
    final value = (code ?? '').trim().toLowerCase();
    if (value.startsWith('auth/')) {
      return value.substring('auth/'.length);
    }
    return value;
  }
}
