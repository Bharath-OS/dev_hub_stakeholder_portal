import 'dart:io';

import 'package:dev_hub_stakeholder_portal/core/constants/app_colors.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_contrast.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_text_styles.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/theme.dart';
import 'package:dev_hub_stakeholder_portal/core/widgets/portal_widgets.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/screens/landing_screen.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/screens/logged_out_screen.dart';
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
import 'package:dev_hub_stakeholder_portal/features/projects/domain/entities/project_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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

  test(
    'web/index.html contains an uncommented viewport meta with width=device-width',
    () {
      final html = File('web/index.html').readAsStringSync();
      final uncommented = html.replaceAll(RegExp(r'<!--[\s\S]*?-->'), '');
      final viewport = RegExp(
        r'''<meta[^>]*name\s*=\s*["']viewport["'][^>]*>''',
        caseSensitive: false,
      ).firstMatch(uncommented);

      expect(
        viewport,
        isNotNull,
        reason: 'viewport meta must not stay commented out',
      );
      expect(viewport!.group(0)!.toLowerCase(), contains('width=device-width'));
    },
  );

  test('web/index.html sets the html lang attribute', () {
    final html = File('web/index.html').readAsStringSync();
    expect(
      html,
      matches(RegExp(r'<html\b[^>]*\blang\s*=', caseSensitive: false)),
    );
  });

  test('Inter is provided as a Flutter font, not only a CSS import', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final pubspecHasInter = RegExp(
      r'''family:\s*['"]?Inter['"]?''',
    ).hasMatch(pubspec);

    final fontFiles = <File>[
      ..._fontFilesUnder('assets'),
      ..._fontFilesUnder('fonts'),
      ..._fontFilesUnder('web/fonts'),
    ];
    final hasInterFile = fontFiles.any(
      (file) => file.path.toLowerCase().contains('inter'),
    );

    final themeFamily = AppTheme.appTheme.textTheme.bodyMedium?.fontFamily;
    final themeUsesInter = themeFamily == 'Inter';

    expect(
      pubspecHasInter || (themeUsesInter && hasInterFile),
      isTrue,
      reason:
          'Bundle Inter in pubspec fonts, or set ThemeData to Inter and ship a font file. A Google Fonts CSS link is not enough.',
    );
  });

  testWidgets(
    'landing, invite, and logged-out screens wrap content in a scroll view',
    (tester) async {
      await setSurface(tester, const Size(360, 480));

      await tester.pumpWidget(const MaterialApp(home: LandingScreen()));
      await tester.pumpAndSettle();
      expect(
        _hasScrollView(),
        isTrue,
        reason: 'LandingScreen content must be scrollable on short viewports',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: portalOverrides(
            prefs: prefs,
            auth: FakeAuthRepository(user: testUser),
            invites: FakeInviteRepository(
              invites: [testInvite(status: InviteStatus.pending)],
            ),
          ),
          child: const MaterialApp(
            home: InviteScreen(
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
      expect(
        _hasScrollView(),
        isTrue,
        reason: 'InviteScreen content must be scrollable on short viewports',
      );

      await tester.pumpWidget(const MaterialApp(home: LoggedOutScreen()));
      await tester.pumpAndSettle();
      expect(
        _hasScrollView(),
        isTrue,
        reason: 'LoggedOutScreen content must be scrollable on short viewports',
      );
    },
  );

  testWidgets('invite screen padding at 360 width uses 16, not 24', (
    tester,
  ) async {
    await setSurface(tester, const Size(360, 800));
    await _pumpInvite(tester, prefs);

    final title = find.text("You're invited to Acme Portal");
    expect(title, findsOneWidget);

    final paddings = tester.widgetList<Padding>(
      find.ancestor(of: title, matching: find.byType(Padding)),
    );
    final resolved = paddings
        .map((padding) => padding.padding.resolve(TextDirection.ltr))
        .where((insets) => insets.left > 0 && insets.left == insets.right)
        .toList();
    expect(resolved, isNotEmpty);
    expect(
      resolved.any((insets) => insets.left == 16),
      isTrue,
      reason: 'Invite page padding at 360 width must use 16',
    );
    expect(
      resolved.any((insets) => insets.left == 24 && insets.top == 24),
      isFalse,
      reason: 'Invite page padding at 360 width must not stay 24',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('PrimaryButton loading spinner color is onPrimary / white', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.appTheme,
        home: Scaffold(
          body: PrimaryButton(label: 'Save', isLoading: true, onPressed: () {}),
        ),
      ),
    );

    final indicator = tester.widget<CircularProgressIndicator>(
      find.byType(CircularProgressIndicator),
    );
    final spinnerColor = indicator.color;
    expect(
      spinnerColor,
      isNotNull,
      reason: 'Loading spinner must set an explicit light color',
    );
    expect(
      spinnerColor == AppColors.onPrimary || spinnerColor == AppColors.white,
      isTrue,
      reason:
          'Loading spinner must use onPrimary / white, not a near-invisible default',
    );

    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    final background =
        button.style?.backgroundColor?.resolve({}) ?? AppColors.primary;
    expect(
      AppContrast.ratio(spinnerColor!, background),
      greaterThanOrEqualTo(AppContrast.uiComponentMinimum),
    );
  });

  testWidgets('filter chips have min tap height 48', (tester) async {
    await setSurface(tester, const Size(800, 1200));
    await _pumpPortal(tester, prefs, samplePortalData());

    final chip = find.ancestor(
      of: find.descendant(
        of: find.byType(InkWell),
        matching: find.text('In Progress'),
      ),
      matching: find.byType(InkWell),
    );
    expect(chip, findsWidgets);
    expect(tester.getSize(chip.first).height, greaterThanOrEqualTo(48));
  });

  testWidgets(
    'portal report at 360 width with overdue tasks and feature chips does not overflow',
    (tester) async {
      await setSurface(tester, const Size(360, 800));
      await _pumpPortal(tester, prefs, _overduePortalData());

      expect(find.textContaining('Features'), findsOneWidget);
      expect(find.text('In Progress'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'team member login and role ellipsize or the team block does not overflow at 600 and 768',
    (tester) async {
      for (final width in [600.0, 768.0]) {
        await setSurface(tester, Size(width, 1200));
        await _pumpPortal(tester, prefs, _longTeamPortalData());
        expect(find.text('The team'), findsOneWidget);
        expect(
          tester.takeException(),
          isNull,
          reason: 'Team block overflowed at width $width',
        );
      }
    },
  );

  testWidgets('home empty state is a designed status, not only a bare sentence', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: portalOverrides(
          prefs: prefs,
          auth: FakeAuthRepository(user: testUser),
          invites: FakeInviteRepository(),
          portal: FakePortalRepository(cards: const []),
        ),
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();

    final bareSentence = find.text(
      'No accepted projects yet. Accept an invitation to see it here.',
    );
    final designedStatus = find.byType(StateView);
    final bodyIcons = find.descendant(
      of: find.byType(Scrollable),
      matching: find.byType(Icon),
    );

    if (bareSentence.evaluate().isNotEmpty) {
      final emptyRoot = find.ancestor(
        of: bareSentence,
        matching: find.byType(Container),
      );
      expect(emptyRoot, findsWidgets);
      final hasIcon = find
          .descendant(of: emptyRoot.first, matching: find.byType(Icon))
          .evaluate()
          .isNotEmpty;
      final hasTitle = tester
          .widgetList<Text>(
            find.descendant(of: emptyRoot.first, matching: find.byType(Text)),
          )
          .any((text) => (text.style?.fontSize ?? 0) >= 20);
      expect(
        hasIcon || hasTitle || designedStatus.evaluate().isNotEmpty,
        isTrue,
        reason:
            'Home empty state must include an icon or a StateView-like title, not only a sentence',
      );
    } else {
      expect(
        designedStatus.evaluate().isNotEmpty || bodyIcons.evaluate().isNotEmpty,
        isTrue,
        reason: 'Home empty state should be a designed status view',
      );
    }
  });

  testWidgets('caption text on home project cards meets 4.5:1 contrast', (
    tester,
  ) async {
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
          portal: FakePortalRepository(
            cards: const [
              ProjectCard(
                id: 'ws-1',
                name: 'Acme Portal',
                avatarUrl: '',
                adminNames: ['Workspace Admin'],
                progressPercent: 40,
                progressLabel: '2 of 5 tasks done',
                organizationName: 'Acme',
                updatedAtLabel: 'Jan 1',
              ),
            ],
          ),
        ),
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();

    expect(find.text('Acme Portal'), findsOneWidget);

    final captionFinder = find.text('Progress');
    expect(captionFinder, findsOneWidget);
    final caption = tester.widget<Text>(captionFinder);
    final color = caption.style?.color ?? AppTextStyles.caption.color;
    expect(color, isNotNull);

    final cardContrast = AppContrast.ratio(
      color!,
      AppColors.surfaceContainerLowest,
    );
    final pageContrast = AppContrast.ratio(color, AppColors.background);
    expect(
      cardContrast >= AppContrast.bodyTextMinimum ||
          AppTextStyles.caption.color == AppColors.captionText,
      isTrue,
      reason:
          'Home card captions must meet 4.5:1 on the card, or caption style must use captionText',
    );
    expect(pageContrast, greaterThanOrEqualTo(AppContrast.bodyTextMinimum));
    expect(AppTextStyles.caption.color, AppColors.captionText);
  });
}

bool _hasScrollView() {
  return find.byType(Scrollable).evaluate().isNotEmpty ||
      find.byType(SingleChildScrollView).evaluate().isNotEmpty ||
      find.byType(ListView).evaluate().isNotEmpty ||
      find.byType(CustomScrollView).evaluate().isNotEmpty;
}

List<File> _fontFilesUnder(String path) {
  final directory = Directory(path);
  if (!directory.existsSync()) return const [];
  return directory.listSync(recursive: true).whereType<File>().where((file) {
    final lower = file.path.toLowerCase();
    return lower.endsWith('.ttf') ||
        lower.endsWith('.otf') ||
        lower.endsWith('.woff') ||
        lower.endsWith('.woff2');
  }).toList();
}

Future<void> _pumpInvite(WidgetTester tester, SharedPreferences prefs) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: portalOverrides(
        prefs: prefs,
        auth: FakeAuthRepository(user: testUser),
        invites: FakeInviteRepository(
          invites: [testInvite(status: InviteStatus.pending)],
        ),
      ),
      child: const MaterialApp(
        home: InviteScreen(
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
}

Future<void> _pumpPortal(
  WidgetTester tester,
  SharedPreferences prefs,
  PortalData data,
) async {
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
        portal: FakePortalRepository(portalData: data),
      ),
      child: const MaterialApp(home: PortalScreen(workspaceId: 'ws-1')),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pumpAndSettle();
}

PortalData _overduePortalData() {
  const tasks = [
    FeatureTask(
      id: '1',
      title: 'Ship the overdue stakeholder invite flow with a very long title',
      teamName: 'Core Platform',
      status: TaskWorkflowStatus.inProgress,
      priority: 'critical',
      assigneeLogins: ['dev1'],
      updatedAt: '2026-01-10',
      dueDate: '2025-12-01',
      isOverdue: true,
      linkedPr: LinkedPr(
        number: 42,
        htmlUrl: 'https://example.com/pr/42',
        state: 'open',
        merged: false,
      ),
    ),
    FeatureTask(
      id: '2',
      title: 'Review billing',
      teamName: 'Core',
      status: TaskWorkflowStatus.inReview,
      priority: 'high',
      assigneeLogins: ['dev2'],
      updatedAt: '2026-01-11',
    ),
  ];

  return PortalSnapshot(
    workspace: const WorkspaceOverview(
      id: 'ws-1',
      name: 'Acme Portal',
      description: 'Client project with overdue work',
      avatarUrl: '',
      organizationName: 'acme',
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
    teams: samplePortalData().teams,
    announcements: samplePortalData().announcements,
  );
}

PortalData _longTeamPortalData() {
  final sample = samplePortalData();
  return PortalSnapshot(
    workspace: sample.workspace,
    progress: sample.progress,
    tasks: sample.tasks,
    milestones: sample.milestones,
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
    announcements: sample.announcements,
  );
}
