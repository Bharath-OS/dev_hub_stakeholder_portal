import 'package:dev_hub_stakeholder_portal/core/error/failures.dart';
import 'package:dev_hub_stakeholder_portal/core/router/routes.dart';
import 'package:dev_hub_stakeholder_portal/core/widgets/portal_widgets.dart';
import 'package:dev_hub_stakeholder_portal/features/home/presentation/screens/home_screen.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/invite_status.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/workspace_invite.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/feature_task.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/task_status.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/workspace_overview.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/repositories/portal_repository.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/progress_calculator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fakes/fake_invite_repository.dart';
import '../fakes/fake_repositories.dart';
import '../support/portal_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;

  setUp(() async {
    prefs = await mockPrefs();
  });

  WorkspaceInvite acceptedAcme() {
    return testInvite(
      status: InviteStatus.accepted,
      linkedAuthUid: 'uid-1',
    );
  }

  Future<void> goTo(WidgetTester tester, String location) async {
    final finder = find.byType(Scaffold);
    expect(finder, findsWidgets);
    GoRouter.of(tester.element(finder.first)).go(location);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();
  }

  testWidgets('accepted project card opens /portal/ws-1 and shows the report', (
    tester,
  ) async {
    await pumpPortalApp(
      tester,
      prefs: prefs,
      auth: FakeAuthRepository(user: testUser),
      invites: FakeInviteRepository(invites: [acceptedAcme()]),
      portal: FakePortalRepository(portalData: samplePortalData()),
    );

    expect(find.text('Your Projects'), findsOneWidget);
    expect(find.text('Acme Portal'), findsOneWidget);

    await tester.tap(find.text('Acme Portal'));
    await tester.pumpAndSettle();

    expect(find.text('Features (1)'), findsOneWidget);
    expect(find.text('Auth flow'), findsOneWidget);
    expect(find.text('Your Projects'), findsWidgets);
  });

  testWidgets(
    'pending invite Accept from home adds the project and can open it',
    (tester) async {
      final invites = FakeInviteRepository(invites: [testInvite()]);
      await pumpPortalApp(
        tester,
        prefs: prefs,
        auth: FakeAuthRepository(user: testUser),
        invites: invites,
        portal: FakePortalRepository(portalData: samplePortalData()),
      );

      expect(find.text('Invitations'), findsOneWidget);
      await tester.tap(find.text('Accept'));
      await tester.pumpAndSettle();

      expect(invites.invites.single.status, InviteStatus.accepted);
      expect(find.text('Acme Portal'), findsWidgets);

      await tester.tap(find.text('Acme Portal').first);
      await tester.pumpAndSettle();

      expect(find.text('Features (1)'), findsOneWidget);
      expect(find.text('Auth flow'), findsOneWidget);
    },
  );

  testWidgets('decline from home asks for confirmation', (tester) async {
    final invites = FakeInviteRepository(invites: [testInvite()]);
    await pumpPortalApp(
      tester,
      prefs: prefs,
      auth: FakeAuthRepository(user: testUser),
      invites: invites,
      portal: FakePortalRepository(portalData: samplePortalData()),
    );

    await tester.tap(find.text('Decline'));
    await tester.pumpAndSettle();

    expect(find.text('Decline this invitation?'), findsOneWidget);
    expect(invites.invites.single.status, InviteStatus.pending);

    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Decline this invitation?'), findsNothing);
    expect(invites.invites.single.status, InviteStatus.pending);
    expect(find.text('Invitations'), findsOneWidget);
  });

  testWidgets(
    'empty accepted projects with only pending invites does not look like a crash',
    (tester) async {
      await pumpPortalApp(
        tester,
        prefs: prefs,
        auth: FakeAuthRepository(user: testUser),
        invites: FakeInviteRepository(invites: [testInvite()]),
        portal: FakePortalRepository(portalData: samplePortalData()),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Your Projects'), findsOneWidget);
      expect(find.text('Invitations'), findsOneWidget);
      expect(find.text('Accept'), findsOneWidget);
      expect(find.text('Acme Portal'), findsOneWidget);
      expect(find.textContaining('Exception'), findsNothing);
    },
  );

  testWidgets(
    'session error is shown as a visible error state, not only raw exception text',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: portalOverrides(
            prefs: prefs,
            auth: FakeAuthRepository(user: testUser),
            invites: _FailingInviteRepository(),
            portal: FakePortalRepository(portalData: samplePortalData()),
          ),
          child: const MaterialApp(home: HomeScreen()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      expect(find.textContaining('Exception:'), findsNothing);
      expect(find.textContaining('Instance of'), findsNothing);
      expect(find.byType(StateView), findsOneWidget);
      expect(find.text('Could not load invitations'), findsOneWidget);
    },
  );

  testWidgets('home at 360 width does not overflow', (tester) async {
    await setSurface(tester, const Size(360, 800));
    await pumpPortalApp(
      tester,
      prefs: prefs,
      auth: FakeAuthRepository(user: testUser),
      invites: FakeInviteRepository(
        invites: [
          acceptedAcme(),
          testInvite(
            id: 'stakeholder-ws-2',
            workspaceId: 'ws-2',
            name: 'A very long pending workspace invitation name',
            token: 'token-ws-2',
          ),
        ],
      ),
      portal: FakePortalRepository(portalData: samplePortalData()),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Your Projects'), findsOneWidget);
    expect(find.text('Invitations'), findsOneWidget);
  });

  testWidgets('accepted stakeholder sees Acme Portal report', (tester) async {
    await pumpPortalApp(
      tester,
      prefs: prefs,
      auth: FakeAuthRepository(user: testUser),
      invites: FakeInviteRepository(invites: [acceptedAcme()]),
      portal: FakePortalRepository(portalData: samplePortalData()),
    );

    await goTo(tester, AppRoutes.portalWorkspace('ws-1'));

    expect(find.text('Acme Portal'), findsWidgets);
    expect(find.text('Features (1)'), findsOneWidget);
    expect(find.text('Read-only stakeholder view · DevHub'), findsOneWidget);
  });

  testWidgets(
    'direct /portal/ws-1 without accepted access does not crash or show report data',
    (tester) async {
      await pumpPortalApp(
        tester,
        prefs: prefs,
        auth: FakeAuthRepository(user: testUser),
        invites: FakeInviteRepository(invites: [testInvite()]),
        portal: FakePortalRepository(portalData: samplePortalData()),
      );

      await goTo(tester, AppRoutes.portalWorkspace('ws-1'));

      expect(tester.takeException(), isNull);
      expect(find.text('Auth flow'), findsNothing);
      expect(find.text('Features (1)'), findsNothing);
      expect(find.text('Includes 50% credit for in-review'), findsNothing);
      expect(find.text('Read-only stakeholder view · DevHub'), findsNothing);
    },
  );

  testWidgets(
    'overdue feature due date includes the word Overdue, not color alone',
    (tester) async {
      await pumpPortalApp(
        tester,
        prefs: prefs,
        auth: FakeAuthRepository(user: testUser),
        invites: FakeInviteRepository(invites: [acceptedAcme()]),
        portal: FakePortalRepository(portalData: _overduePortalData()),
      );

      await goTo(tester, AppRoutes.portalWorkspace('ws-1'));

      expect(find.text('Auth flow'), findsOneWidget);
      expect(find.textContaining('Due'), findsWidgets);

      final dueLabels = tester
          .widgetList<Text>(find.byType(Text))
          .map((text) => text.data ?? text.textSpan?.toPlainText() ?? '')
          .where((value) => value.contains('Due'))
          .toList();
      expect(
        dueLabels.any((value) => value.toLowerCase().contains('overdue')),
        isTrue,
      );
    },
  );

  testWidgets('refresh failure keeps the last report on the portal screen', (
    tester,
  ) async {
    final portal = _FlakyPortalRepository();
    await pumpPortalApp(
      tester,
      prefs: prefs,
      auth: FakeAuthRepository(user: testUser),
      invites: FakeInviteRepository(invites: [acceptedAcme()]),
      portal: portal,
    );

    await goTo(tester, AppRoutes.portalWorkspace('ws-1'));
    expect(find.text('Auth flow'), findsOneWidget);

    portal.failNext = true;
    await tester.tap(find.byTooltip('Refresh'));
    await tester.pumpAndSettle();

    expect(find.text('Acme Portal'), findsWidgets);
    expect(find.text('Auth flow'), findsOneWidget);
    expect(find.text('Could not refresh this project'), findsOneWidget);
  });

  testWidgets('report at 360 width does not overflow', (tester) async {
    await setSurface(tester, const Size(360, 800));
    await pumpPortalApp(
      tester,
      prefs: prefs,
      auth: FakeAuthRepository(user: testUser),
      invites: FakeInviteRepository(invites: [acceptedAcme()]),
      portal: FakePortalRepository(portalData: _overduePortalData()),
    );

    await goTo(tester, AppRoutes.portalWorkspace('ws-1'));

    expect(tester.takeException(), isNull);
    expect(find.text('Features (1)'), findsOneWidget);
  });

  testWidgets('report at 1280 width does not overflow', (tester) async {
    await setSurface(tester, const Size(1280, 800));
    await pumpPortalApp(
      tester,
      prefs: prefs,
      auth: FakeAuthRepository(user: testUser),
      invites: FakeInviteRepository(invites: [acceptedAcme()]),
      portal: FakePortalRepository(portalData: _overduePortalData()),
    );

    await goTo(tester, AppRoutes.portalWorkspace('ws-1'));

    expect(tester.takeException(), isNull);
    expect(find.text('Features (1)'), findsOneWidget);
  });
}

PortalData _overduePortalData() {
  const workspace = WorkspaceOverview(
    id: 'ws-1',
    name: 'Acme Portal',
    description: 'Client project',
    avatarUrl: '',
    organizationName: 'acme',
    updatedAt: '2026-01-01',
  );
  const tasks = [
    FeatureTask(
      id: '1',
      title: 'Auth flow',
      teamName: 'Core',
      status: TaskWorkflowStatus.inReview,
      priority: 'high',
      assigneeLogins: ['dev1'],
      updatedAt: '2026-01-10',
      dueDate: '2020-01-01',
      isOverdue: true,
    ),
  ];
  final progress = const ProgressCalculator().calculate([
    TaskStatusInput(status: TaskWorkflowStatus.inReview, isOverdue: true),
  ]);
  final sample = samplePortalData();
  return PortalSnapshot(
    workspace: workspace,
    progress: progress,
    tasks: tasks,
    milestones: sample.milestones,
    teams: sample.teams,
    announcements: sample.announcements,
  );
}

class _FailingInviteRepository extends FakeInviteRepository {
  @override
  Future<Either<Failure, List<WorkspaceInvite>>> listForEmail(
    String email,
  ) async {
    return left(const ServerFailure('Exception: invite backend exploded'));
  }
}

class _FlakyPortalRepository extends FakePortalRepository {
  _FlakyPortalRepository() : super(portalData: samplePortalData());

  bool failNext = false;

  @override
  Future<Either<Failure, PortalData>> loadPortal(String workspaceId) async {
    if (failNext) {
      return left(const ServerFailure('temporary failure'));
    }
    return super.loadPortal(workspaceId);
  }
}
