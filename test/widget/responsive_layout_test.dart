import 'package:dev_hub_stakeholder_portal/core/constants/theme.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/screens/landing_screen.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/screens/logged_out_screen.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/screens/login_screen.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/screens/unauthorized_screen.dart';
import 'package:dev_hub_stakeholder_portal/features/home/presentation/screens/home_screen.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/invite_status.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/presentation/screens/invite_screen.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/feature_task.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/task_status.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/team_member.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/workspace_overview.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/progress_calculator.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/repositories/portal_repository.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/presentation/screens/portal_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fakes/fake_invite_repository.dart';
import '../fakes/fake_repositories.dart';
import '../support/portal_test_harness.dart';

const _sizes = <Size>[
  Size(320, 568),
  Size(360, 640),
  Size(390, 844),
  Size(568, 320),
  Size(600, 800),
  Size(768, 1024),
  Size(844, 390),
  Size(1024, 768),
  Size(1280, 800),
  Size(1440, 900),
];

Future<void> _setResponsiveSurface(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await setSurface(tester, size);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;

  setUp(() async {
    prefs = await mockPrefs();
  });

  for (final size in _sizes) {
    testWidgets('responsive overflow sweep at ${size.width}x${size.height}', (
      tester,
    ) async {
      await _setResponsiveSurface(tester, size);
      final failures = <String>[];

      Future<void> check(String name, Future<void> Function() pump) async {
        await pump();
        final exception = tester.takeException();
        if (exception != null) {
          failures.add('$name: $exception');
        }
      }

      await check('landing', () async {
        await tester.pumpWidget(
          MaterialApp(theme: AppTheme.appTheme, home: const LandingScreen()),
        );
        await tester.pumpAndSettle();
      });

      await check('login', () async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: portalOverrides(
              prefs: prefs,
              auth: FakeAuthRepository(),
            ),
            child: MaterialApp(
              theme: AppTheme.appTheme,
              home: const LoginScreen(),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pumpAndSettle();
      });

      await check('logged-out', () async {
        await tester.pumpWidget(
          MaterialApp(theme: AppTheme.appTheme, home: const LoggedOutScreen()),
        );
        await tester.pumpAndSettle();
      });

      await check('no-access', () async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: portalOverrides(
              prefs: prefs,
              auth: FakeAuthRepository(user: testUser),
              invites: FakeInviteRepository(),
            ),
            child: MaterialApp(
              theme: AppTheme.appTheme,
              home: const UnauthorizedScreen(),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pumpAndSettle();
      });

      await check('invite', () async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: portalOverrides(
              prefs: prefs,
              auth: FakeAuthRepository(user: testUser),
              invites: FakeInviteRepository(
                invites: [
                  testInvite(
                    name:
                        'A very long workspace invitation name for responsive layout',
                  ),
                ],
              ),
            ),
            child: MaterialApp(
              theme: AppTheme.appTheme,
              home: const InviteScreen(
                workspaceId: 'ws-1',
                inviteId: 'stakeholder-ws-1',
                inviteToken: 'token-ws-1',
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pumpAndSettle();
      });

      await check('home', () async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: portalOverrides(
              prefs: prefs,
              auth: FakeAuthRepository(user: testUser),
              invites: FakeInviteRepository(
                invites: [
                  testInvite(
                    status: InviteStatus.accepted,
                    linkedAuthUid: testUser.uid,
                    name: 'A very long accepted workspace name',
                  ),
                  testInvite(
                    id: 'stakeholder-ws-2',
                    workspaceId: 'ws-2',
                    name: 'A very long pending workspace invitation name',
                    token: 'token-ws-2',
                  ),
                ],
              ),
              portal: FakePortalRepository(portalData: samplePortalData()),
            ),
            child: MaterialApp(
              theme: AppTheme.appTheme,
              home: const HomeScreen(),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pumpAndSettle();
      });

      await check('portal', () async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: portalOverrides(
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
              portal: FakePortalRepository(portalData: _stressPortalData()),
            ),
            child: MaterialApp(
              theme: AppTheme.appTheme,
              home: const PortalScreen(workspaceId: 'ws-1'),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pumpAndSettle();
      });

      expect(failures, isEmpty, reason: failures.join('\n'));
    });
  }

  testWidgets('home uses one, two, and three project columns by width', (
    tester,
  ) async {
    Future<void> pumpHome(Size size) async {
      await _setResponsiveSurface(tester, size);
      await tester.pumpWidget(
        ProviderScope(
          overrides: portalOverrides(
            prefs: prefs,
            auth: FakeAuthRepository(user: testUser),
            invites: FakeInviteRepository(
              invites: [
                testInvite(
                  status: InviteStatus.accepted,
                  linkedAuthUid: testUser.uid,
                ),
                testInvite(
                  id: 'stakeholder-ws-2',
                  workspaceId: 'ws-2',
                  name: 'Beta Portal',
                  token: 'token-ws-2',
                  status: InviteStatus.accepted,
                  linkedAuthUid: testUser.uid,
                ),
                testInvite(
                  id: 'stakeholder-ws-3',
                  workspaceId: 'ws-3',
                  name: 'Gamma Portal',
                  token: 'token-ws-3',
                  status: InviteStatus.accepted,
                  linkedAuthUid: testUser.uid,
                ),
              ],
            ),
            portal: FakePortalRepository(portalData: samplePortalData()),
          ),
          child: MaterialApp(
            theme: AppTheme.appTheme,
            home: const HomeScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();
    }

    await pumpHome(const Size(390, 844));
    final phoneFirst = tester.getTopLeft(find.text('Acme Portal'));
    final phoneSecond = tester.getTopLeft(find.text('ws-2'));
    expect(phoneSecond.dy, greaterThan(phoneFirst.dy + 40));
    expect((phoneSecond.dx - phoneFirst.dx).abs(), lessThan(8));

    await pumpHome(const Size(768, 1024));
    final tabletFirst = tester.getTopLeft(find.text('Acme Portal'));
    final tabletSecond = tester.getTopLeft(find.text('ws-2'));
    final tabletThird = tester.getTopLeft(find.text('ws-3'));
    expect((tabletSecond.dy - tabletFirst.dy).abs(), lessThan(8));
    expect(tabletSecond.dx, greaterThan(tabletFirst.dx + 40));
    expect(tabletThird.dy, greaterThan(tabletFirst.dy + 40));

    await pumpHome(const Size(1280, 800));
    final desktopFirst = tester.getTopLeft(find.text('Acme Portal'));
    final desktopSecond = tester.getTopLeft(find.text('ws-2'));
    final desktopThird = tester.getTopLeft(find.text('ws-3'));
    expect((desktopSecond.dy - desktopFirst.dy).abs(), lessThan(8));
    expect((desktopThird.dy - desktopFirst.dy).abs(), lessThan(8));
    expect(desktopThird.dx, greaterThan(desktopSecond.dx + 40));
  });

  testWidgets('project report stacks on phones and splits on desktop', (
    tester,
  ) async {
    Future<void> pumpPortal(Size size) async {
      await _setResponsiveSurface(tester, size);
      await tester.pumpWidget(
        ProviderScope(
          overrides: portalOverrides(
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
          ),
          child: MaterialApp(
            theme: AppTheme.appTheme,
            home: const PortalScreen(workspaceId: 'ws-1'),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();
    }

    await pumpPortal(const Size(390, 844));
    final phoneProgress = tester.getTopLeft(find.textContaining('%').first);
    final phoneTodo = tester.getTopLeft(find.text('To Do').first);
    expect(phoneTodo.dy, greaterThan(phoneProgress.dy + 40));

    await pumpPortal(const Size(1280, 800));
    final desktopProgress = tester.getTopLeft(find.textContaining('%').first);
    final desktopTodo = tester.getTopLeft(find.text('To Do').first);
    expect(desktopTodo.dx, greaterThan(desktopProgress.dx + 80));
    expect((desktopTodo.dy - desktopProgress.dy).abs(), lessThan(80));
  });
}

PortalData _stressPortalData() {
  const tasks = [
    FeatureTask(
      id: '1',
      title:
          'Ship the overdue stakeholder invite flow with a very long feature title',
      teamName: 'Core Platform Engineering',
      status: TaskWorkflowStatus.inProgress,
      priority: 'critical',
      assigneeLogins: ['dev1'],
      updatedAt: '2026-01-10',
      dueDate: '2025-12-01',
      isOverdue: true,
      linkedPr: LinkedPr(
        number: 128,
        htmlUrl: 'https://example.com/pr/128',
        state: 'open',
        merged: false,
      ),
    ),
  ];

  return PortalSnapshot(
    workspace: const WorkspaceOverview(
      id: 'ws-1',
      name: 'Acme Portal With A Very Long Workspace Name',
      description:
          'Client project with a long description that should wrap cleanly on phones and tablets.',
      avatarUrl: '',
      organizationName: 'acme-organization',
      updatedAt: '2026-01-01',
    ),
    progress: const ProgressCalculator().calculate(
      tasks
          .map(
            (task) =>
                TaskStatusInput(status: task.status, isOverdue: task.isOverdue),
          )
          .toList(),
    ),
    tasks: tasks,
    milestones: samplePortalData().milestones,
    teams: const [
      ProjectTeam(
        id: 't1',
        name: 'Core Platform Engineering',
        avatarUrl: '',
        membersCount: 2,
        members: [
          TeamMember(
            id: '1',
            name: 'Alexandria Catherine Montgomery-Wellington',
            login: 'alexandria-catherine-montgomery-wellington',
            avatarUrl: '',
            role: 'Principal Platform Engineering Lead',
            isTeamLead: true,
          ),
          TeamMember(
            id: '2',
            name: 'Bartholomew Fitzgerald Montgomery',
            login: 'bartholomew-fitzgerald-montgomery',
            avatarUrl: '',
            role: 'Senior Site Reliability Engineer',
            isTeamLead: false,
          ),
        ],
      ),
    ],
    announcements: samplePortalData().announcements,
  );
}
