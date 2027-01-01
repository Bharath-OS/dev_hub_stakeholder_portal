import 'package:dev_hub_stakeholder_portal/core/widgets/portal_widgets.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/screens/logged_out_screen.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/screens/unauthorized_screen.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/invite_status.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/presentation/screens/invite_screen.dart';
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

  testWidgets('no-access uses the redesigned workspace copy', (tester) async {
    await _pumpUnauthorized(tester, prefs);

    expect(
      find.text("You don't have access to any workspaces"),
      findsOneWidget,
    );
    expect(
      find.text('Ask a workspace admin to invite you as a stakeholder'),
      findsOneWidget,
    );
  });

  testWidgets(
    'no-access, logged-out, and invite error states are horizontally centered',
    (tester) async {
      await setSurface(tester, const Size(1280, 800));

      await _pumpUnauthorized(tester, prefs);
      _expectHorizontallyCentered(tester, _noAccessTitle());

      await tester.pumpWidget(const MaterialApp(home: LoggedOutScreen()));
      await tester.pumpAndSettle();
      _expectHorizontallyCentered(tester, find.text("You're signed out"));

      await _pumpInviteError(tester, prefs);
      _expectHorizontallyCentered(tester, find.text('Invitation unavailable'));
    },
  );

  testWidgets('logged-out remains centered', (tester) async {
    for (final size in const [Size(360, 800), Size(1280, 800)]) {
      await setSurface(tester, size);
      await tester.pumpWidget(const MaterialApp(home: LoggedOutScreen()));
      await tester.pumpAndSettle();
      _expectHorizontallyCentered(tester, find.text("You're signed out"));
      _expectHorizontallyCentered(tester, find.text('Sign in again'));
    }
  });
}

Future<void> _pumpUnauthorized(
  WidgetTester tester,
  SharedPreferences prefs,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: portalOverrides(
        prefs: prefs,
        auth: FakeAuthRepository(user: testUser),
        invites: FakeInviteRepository(),
      ),
      child: const MaterialApp(home: UnauthorizedScreen()),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pumpAndSettle();
}

Future<void> _pumpInviteError(
  WidgetTester tester,
  SharedPreferences prefs,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: portalOverrides(
        prefs: prefs,
        auth: FakeAuthRepository(user: testUser),
        invites: FakeInviteRepository(
          invites: [
            testInvite(status: InviteStatus.pending, token: 'different-token'),
          ],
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

Finder _noAccessTitle() {
  final redesigned = find.text("You don't have access to any workspaces");
  if (redesigned.evaluate().isNotEmpty) return redesigned;
  return find.byType(StateView);
}

void _expectHorizontallyCentered(WidgetTester tester, Finder finder) {
  expect(finder, findsWidgets);
  final screenWidth = tester.getSize(find.byType(MaterialApp)).width;
  final target = finder.evaluate().first.widget is StateView
      ? find.descendant(of: finder, matching: find.byType(Text)).first
      : finder.first;
  final centerX = tester.getCenter(target).dx;
  expect(
    centerX,
    closeTo(screenWidth / 2, 12),
    reason: 'Status content should be horizontally centered',
  );
}
