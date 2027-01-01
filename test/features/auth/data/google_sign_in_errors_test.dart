import 'package:dev_hub_stakeholder_portal/core/error/failures.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/data/datasources/google_sign_in_errors.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('maps popup-closed and cancelled codes to a cancelled failure', () {
    expect(
      GoogleSignInErrors.failureForCode('popup-closed-by-user'),
      isA<AuthFailure>().having(
        (f) => f.message,
        'message',
        contains('cancelled'),
      ),
    );
    expect(
      GoogleSignInErrors.failureForCode('cancelled-popup-request'),
      isA<AuthFailure>(),
    );
    expect(
      GoogleSignInErrors.isUserCancellation('popup-closed-by-user'),
      isTrue,
    );
  });

  test('suggests redirect fallback for blocked popup codes', () {
    expect(
      GoogleSignInErrors.shouldFallbackToRedirect('popup-blocked'),
      isTrue,
    );
    expect(
      GoogleSignInErrors.shouldFallbackToRedirect('auth/popup-blocked'),
      isTrue,
    );
    expect(
      GoogleSignInErrors.shouldFallbackToRedirect('popup-closed-by-user'),
      isFalse,
    );
  });
}
