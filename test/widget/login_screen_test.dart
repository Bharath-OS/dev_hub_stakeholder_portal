import 'package:dev_hub_stakeholder_portal/core/di/providers.dart';
import 'package:dev_hub_stakeholder_portal/core/network/connectivity_service.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/usecases/sign_in_with_google.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/usecases/sign_out.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/usecases/verify_stakeholder.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/screens/login_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fakes/fake_repositories.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  Widget buildScope({
    required FakeAuthRepository auth,
    ConnectivityService? connectivity,
  }) {
    return ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        authRepositoryProvider.overrideWithValue(auth),
        signInWithGoogleProvider.overrideWithValue(SignInWithGoogle(auth)),
        signOutProvider.overrideWithValue(SignOut(auth)),
        verifyStakeholderProvider.overrideWithValue(VerifyStakeholder(auth)),
        portalRepositoryProvider.overrideWithValue(FakePortalRepository()),
        connectivityServiceProvider.overrideWithValue(
          connectivity ?? FakeConnectivityService(),
        ),
      ],
      child: const MaterialApp(home: LoginScreen()),
    );
  }

  testWidgets('shows sign in copy and Google button', (tester) async {
    await tester.pumpWidget(buildScope(auth: FakeAuthRepository()));
    await tester.pump();

    expect(find.text('Welcome to DevHub'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
  });

  testWidgets('shows offline banner when offline', (tester) async {
    await tester.pumpWidget(
      buildScope(
        auth: FakeAuthRepository(),
        connectivity: FakeConnectivityService(initialOnline: false),
      ),
    );
    await tester.pump();

    expect(find.textContaining('offline'), findsOneWidget);
  });
}