import 'package:dev_hub_stakeholder_portal/app.dart';
import 'package:dev_hub_stakeholder_portal/core/router/app_router.dart';
import 'package:dev_hub_stakeholder_portal/core/router/routes.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/providers/session_notifier.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/invite_status.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../fakes/fake_invite_repository.dart';
import '../../fakes/fake_repositories.dart';
import '../../support/portal_test_harness.dart';

const _landingCopy =
    'A read-only view of project progress for people invited by a workspace admin.';
const _noAccessTitle = "You don't have access to any workspaces";
const _inviteLink =
    '/invite?workspaceId=ws-1&inviteId=stakeholder-ws-1&token=token-ws-1';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('session defaults are unauthenticated', () {
    const session = SessionState(
      isBootstrapped: true,
      authUser: null,
      invites: [],
      invitesLoaded: false,
      selectedWorkspaceId: null,
      isSigningIn: false,
      errorMessage: null,
    );
    expect(session.isAuthenticated, false);
    expect(AppRoutes.root, '/');
    expect(AppRoutes.login, '/login');
    expect(AppRoutes.home, '/home');
    expect(
      AppRoutes.inviteLink(
        workspaceId: 'ws-1',
        inviteId: 'stakeholder-1',
        inviteToken: 'abc',
      ),
      contains('token=abc'),
    );
  });

  late SharedPreferences prefs;

  setUp(() async {
    prefs = await mockPrefs();
  });

  Future<GoRouter> pumpApp(
    WidgetTester tester, {
    FakeAuthRepository? auth,
    FakeInviteRepository? invites,
    FakePortalRepository? portal,
  }) async {
    await pumpPortalApp(
      tester,
      prefs: prefs,
      auth: auth ?? FakeAuthRepository(),
      invites: invites,
      portal: portal,
    );
    return _routerOf(tester);
  }

  Future<void> goTo(
    WidgetTester tester,
    GoRouter router,
    String location,
  ) async {
    router.go(location);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();
  }

  testWidgets('unauthenticated /home goes to login with redirect', (
    tester,
  ) async {
    final router = await pumpApp(tester);

    await goTo(tester, router, AppRoutes.home);

    _expectNoRouterCrash(tester);
    expect(_currentUri(router).path, AppRoutes.login);
    expect(_redirectOf(router), AppRoutes.home);
    expect(find.text('Continue with Google'), findsOneWidget);
  });

  testWidgets(
    'signed-out user opening an invite goes to login and keeps invite params',
    (tester) async {
      final router = await pumpApp(tester);

      await goTo(tester, router, _inviteLink);

      _expectNoRouterCrash(tester);
      expect(_currentUri(router).path, AppRoutes.login);
      final redirect = _redirectOf(router);
      expect(redirect, isNotNull);
      final inviteUri = Uri.parse(redirect!);
      expect(inviteUri.path, AppRoutes.invite);
      expect(inviteUri.queryParameters['workspaceId'], 'ws-1');
      expect(inviteUri.queryParameters['inviteId'], 'stakeholder-ws-1');
      expect(
        inviteUri.queryParameters['token'] ??
            inviteUri.queryParameters['inviteToken'],
        'token-ws-1',
      );
      expect(find.text('You have a project invitation'), findsOneWidget);
    },
  );

  testWidgets(
    'signed-in user with invites opening / lands on Your Projects',
    (tester) async {
      final router = await pumpApp(
        tester,
        auth: FakeAuthRepository(user: testUser),
        invites: FakeInviteRepository(invites: [testInvite()]),
      );

      _expectNoRouterCrash(tester);
      expect(find.text(_landingCopy), findsNothing);
      expect(find.text('Your Projects'), findsOneWidget);
      expect(_currentUri(router).path, AppRoutes.home);
    },
  );

  testWidgets(
    'after bootstrap a signed-in user with invites is not left on landing copy',
    (tester) async {
      await pumpApp(
        tester,
        auth: FakeAuthRepository(user: testUser),
        invites: FakeInviteRepository(
          invites: [
            testInvite(
              status: InviteStatus.accepted,
              linkedAuthUid: testUser.uid,
            ),
          ],
        ),
        portal: FakePortalRepository(portalData: samplePortalData()),
      );

      _expectNoRouterCrash(tester);
      expect(find.text(_landingCopy), findsNothing);
      expect(find.text('Your Projects'), findsOneWidget);
    },
  );

  for (final path in [
    AppRoutes.root,
    AppRoutes.home,
    AppRoutes.login,
    AppRoutes.noAccess,
  ]) {
    testWidgets(
      'signed-in user with zero invites stays on no-access from $path',
      (tester) async {
        final router = await pumpApp(
          tester,
          auth: FakeAuthRepository(user: testUser),
          invites: FakeInviteRepository(),
        );

        if (_currentUri(router).path != path) {
          await goTo(tester, router, path);
        }

        _expectNoRouterCrash(tester);
        expect(find.text('Page Not Found'), findsNothing);
        expect(find.textContaining('GoException'), findsNothing);
        expect(find.textContaining('redirect loop'), findsNothing);
        expect(find.textContaining(_noAccessTitle), findsWidgets);
        expect(_currentUri(router).path, AppRoutes.noAccess);
      },
    );
  }

  testWidgets(
    'signed-in user with zero invites keeps /login?redirect=invite and opens invite',
    (tester) async {
      final router = await pumpApp(
        tester,
        auth: FakeAuthRepository(user: testUser),
        invites: FakeInviteRepository(),
      );

      await goTo(
        tester,
        router,
        AppRoutes.loginWithRedirect(_inviteLink),
      );

      _expectNoRouterCrash(tester);
      expect(find.textContaining(_noAccessTitle), findsNothing);
      expect(_currentUri(router).path, AppRoutes.invite);
      expect(_currentUri(router).queryParameters['workspaceId'], 'ws-1');
      expect(_currentUri(router).queryParameters['inviteId'], 'stakeholder-ws-1');
      expect(
        _currentUri(router).queryParameters['token'] ??
            _currentUri(router).queryParameters['inviteToken'],
        'token-ws-1',
      );
      expect(
        find.text('Invitation unavailable').evaluate().isNotEmpty ||
            find.textContaining('Invitation not found').evaluate().isNotEmpty ||
            find.textContaining("You're invited").evaluate().isNotEmpty,
        isTrue,
      );
    },
  );

  testWidgets(
    '/portal/:id without accepted access does not crash',
    (tester) async {
      final router = await pumpApp(
        tester,
        auth: FakeAuthRepository(user: testUser),
        invites: FakeInviteRepository(invites: [testInvite()]),
      );

      await goTo(tester, router, AppRoutes.portalWorkspace('ws-1'));

      _expectNoRouterCrash(tester);
      expect(find.text('Page Not Found'), findsNothing);
      expect(find.textContaining('GoException'), findsNothing);
      expect(find.text('Your Projects'), findsOneWidget);
    },
  );

  testWidgets('user with accepted access can open /portal/:id', (tester) async {
    final router = await pumpApp(
      tester,
      auth: FakeAuthRepository(user: testUser),
      invites: FakeInviteRepository(
        invites: [
          testInvite(
            status: InviteStatus.accepted,
            linkedAuthUid: testUser.uid,
          ),
        ],
      ),
      portal: FakePortalRepository(portalData: samplePortalData()),
    );

    await goTo(tester, router, AppRoutes.portalWorkspace('ws-1'));

    _expectNoRouterCrash(tester);
    expect(_currentUri(router).path, AppRoutes.portalWorkspace('ws-1'));
    expect(find.text('Acme Portal'), findsWidgets);
    expect(find.text('Features (1)'), findsOneWidget);
  });

  testWidgets(
    'unknown route shows a centered unavailable message',
    (tester) async {
      await setSurface(tester, const Size(1280, 800));
      final router = await pumpApp(
        tester,
        auth: FakeAuthRepository(user: testUser),
        invites: FakeInviteRepository(invites: [testInvite()]),
      );

      await goTo(tester, router, '/this-route-does-not-exist');

      expect(find.text('Page Not Found'), findsNothing);
      expect(find.textContaining('GoException'), findsNothing);
      expect(find.textContaining('page not found'), findsNothing);
      final unavailable = find.byWidgetPredicate((widget) {
        if (widget is! Text) return false;
        final value = (widget.data ?? widget.textSpan?.toPlainText() ?? '')
            .toLowerCase();
        return value.contains('unavailable');
      });
      expect(unavailable, findsWidgets);
      final messageRect = tester.getRect(unavailable.first);
      final screenWidth = tester.getSize(find.byType(MaterialApp)).width;
      expect((messageRect.center.dx - screenWidth / 2).abs(), lessThan(24));
    },
  );

  testWidgets(
    'unauthenticated /portal/:id goes to login with redirect',
    (tester) async {
      final router = await pumpApp(tester);
      const portalPath = '/portal/ws-1';

      await goTo(tester, router, portalPath);

      _expectNoRouterCrash(tester);
      expect(_currentUri(router).path, AppRoutes.login);
      expect(_redirectOf(router), portalPath);
    },
  );

  testWidgets('signed-in user with invites leaving /login returns home', (
    tester,
  ) async {
    final router = await pumpApp(
      tester,
      auth: FakeAuthRepository(user: testUser),
      invites: FakeInviteRepository(invites: [testInvite()]),
    );

    await goTo(tester, router, AppRoutes.login);

    _expectNoRouterCrash(tester);
    expect(find.text('Your Projects'), findsOneWidget);
    expect(find.text('Continue with Google'), findsNothing);
  });
}

GoRouter _routerOf(WidgetTester tester) {
  final container = ProviderScope.containerOf(
    tester.element(find.byType(DevHubStakeholderApp)),
    listen: false,
  );
  return container.read(goRouterProvider);
}

Uri _currentUri(GoRouter router) {
  return router.routerDelegate.currentConfiguration.uri;
}

String? _redirectOf(GoRouter router) {
  return _currentUri(router).queryParameters['redirect'];
}

void _expectNoRouterCrash(WidgetTester tester) {
  expect(tester.takeException(), isNull);
  expect(find.text('Page Not Found'), findsNothing);
  expect(find.textContaining('GoException'), findsNothing);
  expect(find.textContaining('redirect loop'), findsNothing);
  expect(find.textContaining('too many redirects'), findsNothing);
}
