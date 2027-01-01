import 'package:dev_hub_stakeholder_portal/app.dart';
import 'package:dev_hub_stakeholder_portal/core/router/app_router.dart';
import 'package:dev_hub_stakeholder_portal/core/router/routes.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/invite_status.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../fakes/fake_invite_repository.dart';
import '../../fakes/fake_repositories.dart';
import '../../support/portal_test_harness.dart';

const _inviteWithToken =
    '/invite?workspaceId=ws-1&inviteId=stakeholder-ws-1&token=token-ws-1';
const _inviteWithAlias =
    '/invite?workspaceId=ws-1&inviteId=stakeholder-ws-1&inviteToken=token-ws-1';
const _inviteTrailingQuery =
    '/invite?workspaceId=ws-1&inviteId=stakeholder-ws-1&token=token-ws-1&';
const _noAccessTitle = "You don't have access to any workspaces";

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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

  testWidgets(
    'signed-out trailing invite query still lands on login with invite params',
    (tester) async {
      final router = await pumpApp(tester);

      await goTo(tester, router, _inviteTrailingQuery);

      _expectNoRouterCrash(tester);
      expect(_currentUri(router).path, AppRoutes.login);
      _expectInviteRedirect(router, token: 'token-ws-1');
    },
  );

  testWidgets(
    'signed-out inviteToken alias is preserved on the login redirect',
    (tester) async {
      final router = await pumpApp(tester);

      await goTo(tester, router, _inviteWithAlias);

      _expectNoRouterCrash(tester);
      expect(_currentUri(router).path, AppRoutes.login);
      _expectInviteRedirect(router, token: 'token-ws-1');
    },
  );

  testWidgets(
    'signed-in invitee opening trailing invite query sees the invite screen',
    (tester) async {
      final router = await pumpApp(
        tester,
        auth: FakeAuthRepository(user: testUser),
        invites: FakeInviteRepository(invites: [testInvite()]),
      );

      await goTo(tester, router, _inviteTrailingQuery);

      _expectNoRouterCrash(tester);
      expect(_currentUri(router).path, AppRoutes.invite);
      expect(find.text("You're invited to Acme Portal"), findsOneWidget);
    },
  );

  testWidgets(
    'signed-in invitee opening inviteToken alias sees the invite screen',
    (tester) async {
      final router = await pumpApp(
        tester,
        auth: FakeAuthRepository(user: testUser),
        invites: FakeInviteRepository(invites: [testInvite()]),
      );

      await goTo(tester, router, _inviteWithAlias);

      _expectNoRouterCrash(tester);
      expect(_currentUri(router).path, AppRoutes.invite);
      expect(
        _currentUri(router).queryParameters['inviteToken'] ??
            _currentUri(router).queryParameters['token'],
        'token-ws-1',
      );
      expect(find.text("You're invited to Acme Portal"), findsOneWidget);
    },
  );

  testWidgets(
    'zero-invite signed-in user opening inviteToken alias keeps the invite URL',
    (tester) async {
      final router = await pumpApp(
        tester,
        auth: FakeAuthRepository(user: testUser),
        invites: FakeInviteRepository(),
      );

      await goTo(tester, router, _inviteWithAlias);

      _expectNoRouterCrash(tester);
      expect(_currentUri(router).path, AppRoutes.invite);
      expect(find.textContaining(_noAccessTitle), findsNothing);
      expect(
        find.text('Invitation unavailable').evaluate().isNotEmpty ||
            find.textContaining('Invitation not found').evaluate().isNotEmpty,
        isTrue,
      );
    },
  );

  testWidgets(
    'zero-invite signed-in user opening trailing invite query keeps the invite URL',
    (tester) async {
      final router = await pumpApp(
        tester,
        auth: FakeAuthRepository(user: testUser),
        invites: FakeInviteRepository(),
      );

      await goTo(tester, router, _inviteTrailingQuery);

      _expectNoRouterCrash(tester);
      expect(_currentUri(router).path, AppRoutes.invite);
      expect(_currentUri(router).queryParameters['workspaceId'], 'ws-1');
      expect(find.textContaining(_noAccessTitle), findsNothing);
    },
  );

  testWidgets(
    'zero-invite user on /login?redirect with inviteToken alias opens invite',
    (tester) async {
      final router = await pumpApp(
        tester,
        auth: FakeAuthRepository(user: testUser),
        invites: FakeInviteRepository(),
      );

      await goTo(
        tester,
        router,
        AppRoutes.loginWithRedirect(_inviteWithAlias),
      );

      _expectNoRouterCrash(tester);
      expect(_currentUri(router).path, AppRoutes.invite);
      expect(find.textContaining(_noAccessTitle), findsNothing);
    },
  );

  for (final path in [
    AppRoutes.root,
    AppRoutes.home,
    AppRoutes.login,
    AppRoutes.noAccess,
    AppRoutes.portalWorkspace('ws-1'),
  ]) {
    testWidgets(
      'declined-only account opening $path does not crash or loop',
      (tester) async {
        final router = await pumpApp(
          tester,
          auth: FakeAuthRepository(user: testUser),
          invites: FakeInviteRepository(
            invites: [testInvite(status: InviteStatus.rejected)],
          ),
        );

        await goTo(tester, router, path);

        _expectNoRouterCrash(tester);
        expect(find.text('Page Not Found'), findsNothing);
        expect(find.textContaining('GoException'), findsNothing);
        expect(find.textContaining('redirect loop'), findsNothing);
        expect(
          find.text('Your Projects').evaluate().isNotEmpty ||
              find.textContaining(_noAccessTitle).evaluate().isNotEmpty ||
              find.text('No accepted projects yet. Accept an invitation to see it here.')
                  .evaluate()
                  .isNotEmpty,
          isTrue,
        );
      },
    );
  }

  testWidgets(
    'declined-only account can open the declined invite without crashing',
    (tester) async {
      final router = await pumpApp(
        tester,
        auth: FakeAuthRepository(user: testUser),
        invites: FakeInviteRepository(
          invites: [testInvite(status: InviteStatus.rejected)],
        ),
      );

      await goTo(tester, router, _inviteWithToken);

      _expectNoRouterCrash(tester);
      expect(_currentUri(router).path, AppRoutes.invite);
      expect(find.text('Invitation declined'), findsOneWidget);
    },
  );

  testWidgets(
    '/portal without a workspace id does not crash for a signed-in invitee',
    (tester) async {
      final router = await pumpApp(
        tester,
        auth: FakeAuthRepository(user: testUser),
        invites: FakeInviteRepository(invites: [testInvite()]),
      );

      await goTo(tester, router, AppRoutes.portal);

      _expectNoRouterCrash(tester);
      expect(find.text('Your Projects'), findsOneWidget);
    },
  );

  testWidgets(
    'accepted user opening a workspace they cannot access does not crash',
    (tester) async {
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

      await goTo(tester, router, AppRoutes.portalWorkspace('ws-missing'));

      _expectNoRouterCrash(tester);
      expect(find.text('Page Not Found'), findsNothing);
      expect(find.textContaining('GoException'), findsNothing);
    },
  );

  testWidgets(
    'encoded invite redirect on login keeps workspaceId inviteId and token',
    (tester) async {
      final router = await pumpApp(tester);
      final encoded = Uri(
        path: AppRoutes.login,
        queryParameters: {'redirect': _inviteWithToken},
      ).toString();

      await goTo(tester, router, encoded);

      _expectNoRouterCrash(tester);
      expect(_currentUri(router).path, AppRoutes.login);
      _expectInviteRedirect(router, token: 'token-ws-1');
    },
  );

  testWidgets(
    'signed-out /no-access goes to login with a return redirect',
    (tester) async {
      final router = await pumpApp(tester);

      await goTo(tester, router, AppRoutes.noAccess);

      _expectNoRouterCrash(tester);
      expect(_currentUri(router).path, AppRoutes.login);
      expect(_redirectOf(router), AppRoutes.noAccess);
    },
  );

  testWidgets(
    'pending-only signed-in user opening /home stays on Your Projects',
    (tester) async {
      await setSurface(tester, const Size(1280, 800));
      final router = await pumpApp(
        tester,
        auth: FakeAuthRepository(user: testUser),
        invites: FakeInviteRepository(invites: [testInvite()]),
      );

      await goTo(tester, router, AppRoutes.home);

      _expectNoRouterCrash(tester);
      expect(_currentUri(router).path, AppRoutes.home);
      expect(find.text('Your Projects'), findsOneWidget);
      expect(
        find.text(
          'A read-only view of project progress for people invited by a workspace admin.',
        ),
        findsNothing,
      );
    },
  );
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

void _expectInviteRedirect(GoRouter router, {required String token}) {
  final redirect = _redirectOf(router);
  expect(redirect, isNotNull, reason: 'login must keep a redirect query');
  final inviteUri = Uri.parse(redirect!);
  expect(inviteUri.path, AppRoutes.invite);
  expect(inviteUri.queryParameters['workspaceId'], 'ws-1');
  expect(inviteUri.queryParameters['inviteId'], 'stakeholder-ws-1');
  expect(
    inviteUri.queryParameters['token'] ??
        inviteUri.queryParameters['inviteToken'],
    token,
  );
}

void _expectNoRouterCrash(WidgetTester tester) {
  expect(tester.takeException(), isNull);
  expect(find.text('Page Not Found'), findsNothing);
  expect(find.textContaining('GoException'), findsNothing);
  expect(find.textContaining('redirect loop'), findsNothing);
  expect(find.textContaining('too many redirects'), findsNothing);
}
