import 'package:dev_hub_stakeholder_portal/app.dart';
import 'package:dev_hub_stakeholder_portal/core/router/app_router.dart';
import 'package:dev_hub_stakeholder_portal/core/router/routes.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/invite_status.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fakes/fake_invite_repository.dart';
import '../fakes/fake_repositories.dart';
import '../support/portal_test_harness.dart';

const _noAccessTitle = "You don't have access to any workspaces";
const _noAccessInviteHint =
    'Ask a workspace admin to invite you as a stakeholder';
const _inviteLink =
    '/invite?workspaceId=ws-1&inviteId=stakeholder-ws-1&token=token-ws-1';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;

  setUp(() async {
    prefs = await mockPrefs();
  });

  Future<GoRouter> pumpSignedInEmptyInvites(WidgetTester tester) async {
    await pumpPortalApp(
      tester,
      prefs: prefs,
      auth: FakeAuthRepository(user: testUser),
      invites: FakeInviteRepository(),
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
    'empty-invite signed-in app pumpAndSettle ends on no-access copy',
    (tester) async {
      await pumpSignedInEmptyInvites(tester);

      _expectNoRouterCrash(tester);
      _expectDesignedNoAccess(tester);
      expect(find.text('Page Not Found'), findsNothing);
      expect(find.textContaining('GoException'), findsNothing);
      expect(find.textContaining('redirect loop'), findsNothing);
    },
  );

  testWidgets('no-access page shows the designed copy and signed-in email', (
    tester,
  ) async {
    final router = await pumpSignedInEmptyInvites(tester);
    await goTo(tester, router, AppRoutes.noAccess);

    _expectNoRouterCrash(tester);
    _expectDesignedNoAccess(tester);
    expect(find.textContaining(testUser.email), findsWidgets);
    expect(
      find.text('Switch account').evaluate().isNotEmpty ||
          find.text('Sign in with another account').evaluate().isNotEmpty,
      isTrue,
    );
    await _expectLogOutAction(tester);
  });

  testWidgets(
    'no-access message is horizontally centered at 1280x800',
    (tester) async {
      await setSurface(tester, const Size(1280, 800));
      await pumpSignedInEmptyInvites(tester);

      _expectNoRouterCrash(tester);
      _expectDesignedNoAccess(tester);
      _expectMessageCentered(tester, _noAccessInviteHint);
    },
  );

  testWidgets(
    'no-access message is horizontally centered at 360x800',
    (tester) async {
      await setSurface(tester, const Size(360, 800));
      await pumpSignedInEmptyInvites(tester);

      _expectNoRouterCrash(tester);
      _expectDesignedNoAccess(tester);
      _expectMessageCentered(tester, _noAccessInviteHint);
    },
  );

  testWidgets(
    'app-bar logo tap on no-access does not send the user into a crash',
    (tester) async {
      await pumpSignedInEmptyInvites(tester);

      _expectNoRouterCrash(tester);
      _expectDesignedNoAccess(tester);

      final logo = find.bySemanticsLabel('DevHub');
      expect(logo, findsWidgets);
      await tester.tap(logo.first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      _expectNoRouterCrash(tester);
      _expectDesignedNoAccess(tester);
      expect(find.text('Page Not Found'), findsNothing);
      expect(find.textContaining('GoException'), findsNothing);
      expect(find.textContaining('redirect loop'), findsNothing);
    },
  );

  testWidgets(
    'invite error Go to home for a user with no invites ends on no-access',
    (tester) async {
      final router = await pumpSignedInEmptyInvites(tester);
      await goTo(tester, router, _inviteLink);

      _expectNoRouterCrash(tester);
      expect(_currentUri(router).path, AppRoutes.invite);
      expect(find.text('Go to home'), findsOneWidget);

      await tester.tap(find.text('Go to home'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      _expectNoRouterCrash(tester);
      _expectDesignedNoAccess(tester);
      expect(find.text('Page Not Found'), findsNothing);
      expect(find.textContaining('GoException'), findsNothing);
    },
  );

  testWidgets(
    'zero-invite login redirect to invite opens the invite screen',
    (tester) async {
      final router = await pumpSignedInEmptyInvites(tester);

      await goTo(
        tester,
        router,
        AppRoutes.loginWithRedirect(_inviteLink),
      );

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
    'signed-in invited user after bootstrap sees Your Projects not landing',
    (tester) async {
      await pumpPortalApp(
        tester,
        prefs: prefs,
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
      expect(find.text('Your Projects'), findsOneWidget);
      expect(
        find.text(
          'A read-only view of project progress for people invited by a workspace admin.',
        ),
        findsNothing,
      );
    },
  );

  testWidgets(
    'declined-only signed-in pumpAndSettle does not crash',
    (tester) async {
      await pumpPortalApp(
        tester,
        prefs: prefs,
        auth: FakeAuthRepository(user: testUser),
        invites: FakeInviteRepository(
          invites: [testInvite(status: InviteStatus.rejected)],
        ),
      );

      _expectNoRouterCrash(tester);
      expect(find.text('Page Not Found'), findsNothing);
      expect(find.textContaining('redirect loop'), findsNothing);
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

void _expectDesignedNoAccess(WidgetTester tester) {
  expect(
    find.textContaining(_noAccessTitle).evaluate().isNotEmpty ||
        find.textContaining(_noAccessInviteHint).evaluate().isNotEmpty,
    isTrue,
    reason: 'no-access title or message should explain missing workspace access',
  );
  expect(find.textContaining(_noAccessTitle), findsWidgets);
  expect(find.textContaining(_noAccessInviteHint), findsWidgets);
}

void _expectMessageCentered(WidgetTester tester, String message) {
  final finder = find.textContaining(message);
  expect(finder, findsWidgets);
  final rect = tester.getRect(finder.first);
  final screenWidth = tester.getSize(find.byType(MaterialApp)).width;
  expect((rect.center.dx - screenWidth / 2).abs(), lessThan(24));
}

Future<void> _expectLogOutAction(WidgetTester tester) async {
  if (find.text('Log out').evaluate().isEmpty) {
    final account = find.byTooltip('Account');
    if (account.evaluate().isNotEmpty) {
      await tester.tap(account);
      await tester.pumpAndSettle();
    }
  }
  expect(find.text('Log out'), findsWidgets);
}

void _expectNoRouterCrash(WidgetTester tester) {
  expect(tester.takeException(), isNull);
  expect(find.text('Page Not Found'), findsNothing);
  expect(find.textContaining('GoException'), findsNothing);
  expect(find.textContaining('redirect loop'), findsNothing);
  expect(find.textContaining('too many redirects'), findsNothing);
}
