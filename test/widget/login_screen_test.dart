import 'package:dev_hub_stakeholder_portal/core/di/providers.dart';
import 'package:dev_hub_stakeholder_portal/core/error/failures.dart';
import 'package:dev_hub_stakeholder_portal/core/network/connectivity_service.dart';
import 'package:dev_hub_stakeholder_portal/core/router/routes.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/data/datasources/google_sign_in_errors.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/usecases/sign_in_with_google.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/usecases/sign_out.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/screens/landing_screen.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/screens/login_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fakes/fake_invite_repository.dart';
import '../fakes/fake_repositories.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  Widget wrap({
    required FakeAuthRepository auth,
    required Widget child,
    ConnectivityService? connectivity,
  }) {
    return ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        authRepositoryProvider.overrideWithValue(auth),
        signInWithGoogleProvider.overrideWithValue(SignInWithGoogle(auth)),
        signOutProvider.overrideWithValue(SignOut(auth)),
        inviteRepositoryProvider.overrideWithValue(FakeInviteRepository()),
        portalRepositoryProvider.overrideWithValue(FakePortalRepository()),
        connectivityServiceProvider.overrideWithValue(
          connectivity ?? FakeConnectivityService(),
        ),
      ],
      child: child,
    );
  }

  testWidgets('shows sign in copy and Google button', (tester) async {
    await tester.pumpWidget(
      wrap(
        auth: FakeAuthRepository(),
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    await tester.pump();

    expect(find.text('DevHub Stakeholder Portal'), findsOneWidget);
    expect(
      find.text('Sign in with Google to view projects shared with you.'),
      findsOneWidget,
    );
    expect(find.text('Continue with Google'), findsOneWidget);
  });

  testWidgets('shows invite-aware copy when redirect is an invite link', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: AppRoutes.loginWithRedirect(
        AppRoutes.inviteLink(
          workspaceId: 'ws-1',
          inviteId: 'inv-1',
          inviteToken: 'token-1',
        ),
      ),
      routes: [
        GoRoute(
          path: AppRoutes.login,
          builder: (context, state) => const LoginScreen(),
        ),
      ],
    );

    await tester.pumpWidget(
      wrap(
        auth: FakeAuthRepository(),
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('You have a project invitation'), findsOneWidget);
    expect(
      find.text('Sign in with the email that received the invite to view it.'),
      findsOneWidget,
    );
  });

  testWidgets('cancelled Google popup resets the button for retry', (
    tester,
  ) async {
    final auth = FakeAuthRepository(
      signInFailure: const AuthFailure(GoogleSignInErrors.cancelledMessage),
    );

    await tester.pumpWidget(
      wrap(
        auth: auth,
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();

    expect(find.text(GoogleSignInErrors.cancelledMessage), findsOneWidget);
    expect(find.text('Try again with Google'), findsOneWidget);
    expect(find.text('Signing in...'), findsNothing);
  });

  testWidgets('shows offline banner when offline', (tester) async {
    await tester.pumpWidget(
      wrap(
        auth: FakeAuthRepository(),
        connectivity: FakeConnectivityService(initialOnline: false),
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    await tester.pump();

    expect(find.textContaining('offline'), findsOneWidget);
  });

  testWidgets('landing page explains the portal', (tester) async {
    final router = GoRouter(
      initialLocation: AppRoutes.root,
      routes: [
        GoRoute(
          path: AppRoutes.root,
          builder: (context, state) => const LandingScreen(),
        ),
        GoRoute(
          path: AppRoutes.login,
          builder: (context, state) => const LoginScreen(),
        ),
      ],
    );

    await tester.pumpWidget(
      wrap(
        auth: FakeAuthRepository(),
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('DevHub Stakeholder Portal'), findsOneWidget);
    expect(find.textContaining('read-only view'), findsOneWidget);
    expect(find.text('Sign in with Google'), findsOneWidget);

    await tester.tap(find.text('Sign in with Google'));
    await tester.pumpAndSettle();
    expect(find.text('Continue with Google'), findsOneWidget);
  });
}
