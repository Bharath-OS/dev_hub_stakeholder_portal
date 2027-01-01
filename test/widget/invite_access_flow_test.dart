import 'package:dev_hub_stakeholder_portal/app.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_layout.dart';
import 'package:dev_hub_stakeholder_portal/core/error/failures.dart';
import 'package:dev_hub_stakeholder_portal/core/router/app_router.dart';
import 'package:dev_hub_stakeholder_portal/core/router/routes.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/screens/login_screen.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/screens/unauthorized_screen.dart';
import 'package:dev_hub_stakeholder_portal/features/home/presentation/screens/home_screen.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/invite_status.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/workspace_invite.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/presentation/screens/invite_screen.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/presentation/screens/portal_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fakes/fake_invite_repository.dart';
import '../fakes/fake_repositories.dart';
import '../support/portal_test_harness.dart';

const _loadPermissionMessage =
    'This invitation could not be loaded. Sign in with the invited Google account, or ask the project admin to confirm the invite.';

class _GetFailureInviteRepository extends FakeInviteRepository {
  _GetFailureInviteRepository({required this.failure, super.invites});

  final Failure failure;

  @override
  Future<Either<Failure, WorkspaceInvite>> getInvite({
    required String workspaceId,
    required String inviteId,
  }) async {
    return left(failure);
  }
}

Finder _inviteCardAround(Finder content) {
  return find.ancestor(
    of: content,
    matching: find.byWidgetPredicate((widget) {
      if (widget is Card) return true;
      BoxDecoration? decoration;
      if (widget is DecoratedBox && widget.decoration is BoxDecoration) {
        decoration = widget.decoration as BoxDecoration;
      } else if (widget is Container && widget.decoration is BoxDecoration) {
        decoration = widget.decoration as BoxDecoration;
      }
      if (decoration == null) return false;
      return decoration.border != null ||
          decoration.borderRadius != null ||
          decoration.boxShadow != null ||
          (decoration.color != null && decoration.color != Colors.transparent);
    }),
  );
}

Future<GoRouter> _openFullAppInvite(
  WidgetTester tester, {
  required SharedPreferences prefs,
  required FakeAuthRepository auth,
  required FakeInviteRepository invites,
  FakePortalRepository? portal,
  String workspaceId = 'ws-1',
  String inviteId = 'stakeholder-ws-1',
  String inviteToken = 'token-ws-1',
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: portalOverrides(
        prefs: prefs,
        auth: auth,
        invites: invites,
        portal: portal,
      ),
      child: const DevHubStakeholderApp(),
    ),
  );
  await tester.pump();

  final router = ProviderScope.containerOf(
    tester.element(find.byType(DevHubStakeholderApp)),
  ).read(goRouterProvider);

  router.go(
    AppRoutes.inviteLink(
      workspaceId: workspaceId,
      inviteId: inviteId,
      inviteToken: inviteToken,
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pumpAndSettle();
  return router;
}

Future<void> _pumpInviteScreen(
  WidgetTester tester, {
  required SharedPreferences prefs,
  required FakeAuthRepository auth,
  required FakeInviteRepository invites,
  FakePortalRepository? portal,
  String workspaceId = 'ws-1',
  String inviteId = 'stakeholder-ws-1',
  String inviteToken = 'token-ws-1',
}) async {
  final router = GoRouter(
    initialLocation: AppRoutes.inviteLink(
      workspaceId: workspaceId,
      inviteId: inviteId,
      inviteToken: inviteToken,
    ),
    routes: [
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.noAccess,
        builder: (context, state) => const UnauthorizedScreen(),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.invite,
        builder: (context, state) => InviteScreen(
          workspaceId: state.uri.queryParameters['workspaceId'] ?? '',
          inviteId: state.uri.queryParameters['inviteId'] ?? '',
          inviteToken:
              state.uri.queryParameters['token'] ??
              state.uri.queryParameters['inviteToken'] ??
              '',
        ),
      ),
      GoRoute(
        path: '${AppRoutes.portal}/:workspaceId',
        builder: (context, state) =>
            PortalScreen(workspaceId: state.pathParameters['workspaceId']),
      ),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: portalOverrides(
        prefs: prefs,
        auth: auth,
        invites: invites,
        portal: portal,
      ),
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;

  setUp(() async {
    prefs = await mockPrefs();
  });

  testWidgets(
    'pending invite shows accept, decline, workspace name, card layout, and scroll',
    (tester) async {
      await _pumpInviteScreen(
        tester,
        prefs: prefs,
        auth: FakeAuthRepository(user: testUser),
        invites: FakeInviteRepository(invites: [testInvite()]),
      );

      expect(find.text("You're invited to Acme Portal"), findsOneWidget);
      expect(find.text('Accept'), findsOneWidget);
      expect(find.text('Decline'), findsOneWidget);

      final constrained = tester.widgetList<ConstrainedBox>(
        find.byType(ConstrainedBox),
      );
      expect(
        constrained.any(
          (box) => box.constraints.maxWidth == AppLayout.inviteCardMaxWidth,
        ),
        isTrue,
      );
      expect(
        _inviteCardAround(find.text("You're invited to Acme Portal")),
        findsWidgets,
        reason: 'Pending invite content must sit in a card-like surface',
      );
    },
  );

  testWidgets('pending invite page is scrollable', (tester) async {
    await setSurface(tester, const Size(360, 480));
    await _pumpInviteScreen(
      tester,
      prefs: prefs,
      auth: FakeAuthRepository(user: testUser),
      invites: FakeInviteRepository(invites: [testInvite()]),
    );

    expect(find.text("You're invited to Acme Portal"), findsOneWidget);
    expect(
      find.byType(Scrollable),
      findsWidgets,
      reason: 'Invite page must be scrollable on short viewports',
    );
  });

  testWidgets(
    'accepting a pending invite opens that project report, not only home',
    (tester) async {
      await pumpPortalApp(
        tester,
        prefs: prefs,
        auth: FakeAuthRepository(user: testUser),
        invites: FakeInviteRepository(invites: [testInvite()]),
        portal: FakePortalRepository(portalData: samplePortalData()),
      );

      final router = ProviderScope.containerOf(
        tester.element(find.byType(DevHubStakeholderApp)),
      ).read(goRouterProvider);
      router.go(
        AppRoutes.inviteLink(
          workspaceId: 'ws-1',
          inviteId: 'stakeholder-ws-1',
          inviteToken: 'token-ws-1',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text("You're invited to Acme Portal"), findsOneWidget);
      await tester.tap(find.text('Accept'));
      await tester.pumpAndSettle();

      expect(find.byType(PortalScreen), findsOneWidget);
      expect(find.byType(InviteScreen), findsNothing);
      expect(find.text('Acme Portal'), findsWidgets);
      expect(find.text('Features (1)'), findsOneWidget);
      expect(find.text("You're invited to Acme Portal"), findsNothing);
      expect(
        router.routeInformationProvider.value.uri.path,
        AppRoutes.portalWorkspace('ws-1'),
      );
    },
  );

  testWidgets(
    'already accepted invite auto-opens the project after identity verification',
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

      final router = ProviderScope.containerOf(
        tester.element(find.byType(DevHubStakeholderApp)),
      ).read(goRouterProvider);
      router.go(
        AppRoutes.inviteLink(
          workspaceId: 'ws-1',
          inviteId: 'stakeholder-ws-1',
          inviteToken: 'token-ws-1',
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      expect(find.text('Already accepted'), findsNothing);
      expect(find.text('Open project'), findsNothing);
      expect(find.byType(PortalScreen), findsOneWidget);
      expect(find.text('Features (1)'), findsOneWidget);
      expect(
        router.routeInformationProvider.value.uri.path,
        AppRoutes.portalWorkspace('ws-1'),
      );
    },
  );

  testWidgets(
    'already accepted invite linked to another uid shows an access error',
    (tester) async {
      await _pumpInviteScreen(
        tester,
        prefs: prefs,
        auth: FakeAuthRepository(user: testUser),
        invites: FakeInviteRepository(
          invites: [
            testInvite(
              status: InviteStatus.accepted,
              linkedAuthUid: otherUser.uid,
            ),
          ],
        ),
        portal: FakePortalRepository(portalData: samplePortalData()),
      );

      expect(find.text('Already accepted'), findsNothing);
      expect(find.text('Open project'), findsNothing);
      expect(find.textContaining('already have access'), findsNothing);
      expect(find.byType(PortalScreen), findsNothing);
      expect(
        find.textContaining(
          RegExp(
            r'(cannot|unable|not).{0,48}(open|access)|linked to another|different account|another Google account',
            caseSensitive: false,
          ),
        ),
        findsWidgets,
      );
    },
  );

  testWidgets(
    'permission denied for a different signed-in account offers Switch account and keeps the invite URL',
    (tester) async {
      final router = await _openFullAppInvite(
        tester,
        prefs: prefs,
        auth: FakeAuthRepository(user: otherUser),
        invites: _GetFailureInviteRepository(
          failure: const UnauthorizedFailure(_loadPermissionMessage),
          invites: [testInvite()],
        ),
      );

      expect(find.text('Switch account'), findsOneWidget);
      expect(find.text('Go to home'), findsNothing);
      expect(find.textContaining(otherUser.email), findsWidgets);

      await tester.tap(find.text('Switch account'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      final uri = router.routeInformationProvider.value.uri;
      expect(uri.path, AppRoutes.login);
      expect(uri.queryParameters['redirect'], contains(AppRoutes.invite));
      expect(uri.queryParameters['redirect'], contains('workspaceId=ws-1'));
      expect(
        uri.queryParameters['redirect'],
        contains('inviteId=stakeholder-ws-1'),
      );
      expect(uri.queryParameters['redirect'], contains('token=token-ws-1'));
    },
  );

  testWidgets('invite failure screen shows the signed-in email', (
    tester,
  ) async {
    await _pumpInviteScreen(
      tester,
      prefs: prefs,
      auth: FakeAuthRepository(user: otherUser),
      invites: _GetFailureInviteRepository(
        failure: const UnauthorizedFailure(_loadPermissionMessage),
        invites: [testInvite()],
      ),
    );

    expect(find.text('Invitation unavailable'), findsOneWidget);
    expect(find.textContaining(otherUser.email), findsWidgets);
  });

  testWidgets(
    'declined invite shows declined copy and a safe navigation action',
    (tester) async {
      await pumpPortalApp(
        tester,
        prefs: prefs,
        auth: FakeAuthRepository(user: testUser),
        invites: FakeInviteRepository(
          invites: [testInvite(status: InviteStatus.rejected)],
        ),
      );

      final router = ProviderScope.containerOf(
        tester.element(find.byType(DevHubStakeholderApp)),
      ).read(goRouterProvider);
      router.go(
        AppRoutes.inviteLink(
          workspaceId: 'ws-1',
          inviteId: 'stakeholder-ws-1',
          inviteToken: 'token-ws-1',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Invitation declined'), findsOneWidget);
      expect(find.text('Go to home'), findsOneWidget);

      await tester.tap(find.text('Go to home'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Page Not Found'), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
    },
  );

  testWidgets('unknown invite status shows unavailable, not declined', (
    tester,
  ) async {
    await _pumpInviteScreen(
      tester,
      prefs: prefs,
      auth: FakeAuthRepository(user: testUser),
      invites: FakeInviteRepository(
        invites: [testInvite(status: InviteStatus.unknown)],
      ),
    );

    expect(find.text('Invitation unavailable'), findsOneWidget);
    expect(find.text('Invitation declined'), findsNothing);
    expect(find.textContaining('cannot be opened'), findsOneWidget);
  });

  testWidgets('invite screen at 360 width does not overflow', (tester) async {
    await setSurface(tester, const Size(360, 480));
    await _pumpInviteScreen(
      tester,
      prefs: prefs,
      auth: FakeAuthRepository(user: testUser),
      invites: FakeInviteRepository(invites: [testInvite()]),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Accept'), findsOneWidget);
    expect(find.text('Decline'), findsOneWidget);
    expect(find.text("You're invited to Acme Portal"), findsOneWidget);
  });

  testWidgets(
    'Go to home from invite unavailable with no invites lands on no-access',
    (tester) async {
      final router = await _openFullAppInvite(
        tester,
        prefs: prefs,
        auth: FakeAuthRepository(user: otherUser),
        invites: FakeInviteRepository(invites: [testInvite()]),
        inviteToken: 'wrong-token',
      );

      expect(find.text('Invitation unavailable'), findsOneWidget);
      expect(find.text('Go to home'), findsOneWidget);

      Object? navigationError;
      try {
        await tester.tap(find.text('Go to home'));
        await tester.pumpAndSettle();
      } catch (error) {
        navigationError = error;
      }

      expect(
        navigationError,
        isNull,
        reason: 'Go to home must not crash or redirect-loop',
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Page Not Found'), findsNothing);
      expect(find.textContaining('redirect loop'), findsNothing);
      expect(
        router.routeInformationProvider.value.uri.path,
        AppRoutes.noAccess,
      );
      expect(find.byType(UnauthorizedScreen), findsOneWidget);
    },
  );
}
