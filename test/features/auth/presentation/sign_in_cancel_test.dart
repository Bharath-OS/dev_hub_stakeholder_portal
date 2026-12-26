import 'package:dev_hub_stakeholder_portal/core/di/providers.dart';
import 'package:dev_hub_stakeholder_portal/core/error/failures.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/data/datasources/google_sign_in_errors.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/usecases/sign_in_with_google.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/usecases/sign_out.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/providers/session_notifier.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../fakes/fake_invite_repository.dart';
import '../../../fakes/fake_repositories.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('cancelled Google sign-in clears Signing in state', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final auth = FakeAuthRepository(
      signInFailure: const AuthFailure(GoogleSignInErrors.cancelledMessage),
    );

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        authRepositoryProvider.overrideWithValue(auth),
        signInWithGoogleProvider.overrideWithValue(SignInWithGoogle(auth)),
        signOutProvider.overrideWithValue(SignOut(auth)),
        inviteRepositoryProvider.overrideWithValue(FakeInviteRepository()),
      ],
    );
    addTearDown(container.dispose);

    final notifier = container.read(sessionNotifierProvider.notifier);
    await notifier.bootstrap();
    await notifier.signInWithGoogle();

    final state = container.read(sessionNotifierProvider);
    expect(state.isSigningIn, isFalse);
    expect(state.errorMessage, GoogleSignInErrors.cancelledMessage);
  });
}
