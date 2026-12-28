import 'package:dev_hub_stakeholder_portal/core/di/providers.dart';
import 'package:dev_hub_stakeholder_portal/core/network/connectivity_service.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/entities/auth_user.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/usecases/sign_in_with_google.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/usecases/sign_out.dart';
import 'package:dev_hub_stakeholder_portal/features/home/presentation/screens/home_screen.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/invite_status.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/workspace_invite.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/presentation/screens/invite_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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

  const user = AuthUser(
    uid: 'uid-1',
    email: 'client@example.com',
    displayName: 'Client',
    photoUrl: '',
    emailVerified: true,
  );

  WorkspaceInvite invite({
    required String workspaceId,
    required String name,
    required InviteStatus status,
  }) {
    return WorkspaceInvite(
      id: 'stakeholder-$workspaceId',
      workspaceId: workspaceId,
      workspaceName: name,
      email: 'client@example.com',
      inviteToken: 'token-$workspaceId',
      status: status,
      invitedBy: 'admin-1',
      linkedAuthUid: status == InviteStatus.accepted ? 'uid-1' : null,
    );
  }

  Future<void> pumpInvite(
    WidgetTester tester, {
    required FakeInviteRepository invites,
    required FakeAuthRepository auth,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(auth),
          signInWithGoogleProvider.overrideWithValue(SignInWithGoogle(auth)),
          signOutProvider.overrideWithValue(SignOut(auth)),
          inviteRepositoryProvider.overrideWithValue(invites),
          portalRepositoryProvider.overrideWithValue(FakePortalRepository()),
          connectivityServiceProvider.overrideWithValue(
            FakeConnectivityService(),
          ),
        ],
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

  testWidgets('invite screen shows workspace name and accept decline actions', (
    tester,
  ) async {
    final auth = FakeAuthRepository(user: user);
    final invites = FakeInviteRepository(
      invites: [
        invite(
          workspaceId: 'ws-1',
          name: 'Acme Portal',
          status: InviteStatus.pending,
        ),
      ],
    );

    await pumpInvite(tester, invites: invites, auth: auth);

    expect(find.text("You're invited to Acme Portal"), findsOneWidget);
    expect(find.text('Invited by admin-1'), findsOneWidget);
    expect(find.text('Accept'), findsOneWidget);
    expect(find.text('Decline'), findsOneWidget);
  });

  testWidgets('decline shows confirmation and home action', (tester) async {
    final auth = FakeAuthRepository(user: user);
    final invites = FakeInviteRepository(
      invites: [
        invite(
          workspaceId: 'ws-1',
          name: 'Acme Portal',
          status: InviteStatus.pending,
        ),
      ],
    );

    await pumpInvite(tester, invites: invites, auth: auth);
    await tester.tap(find.text('Decline'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Decline'));
    await tester.pumpAndSettle();

    expect(find.text('Invitation declined'), findsOneWidget);
    expect(find.text('Go to home'), findsOneWidget);
    expect(invites.invites.single.status, InviteStatus.rejected);
  });

  testWidgets('home lists accepted projects and pending invites', (
    tester,
  ) async {
    final auth = FakeAuthRepository(user: user);
    final invites = FakeInviteRepository(
      invites: [
        invite(
          workspaceId: 'ws-1',
          name: 'Acme Portal',
          status: InviteStatus.accepted,
        ),
        invite(workspaceId: 'ws-2', name: 'Beta', status: InviteStatus.pending),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(auth),
          signInWithGoogleProvider.overrideWithValue(SignInWithGoogle(auth)),
          signOutProvider.overrideWithValue(SignOut(auth)),
          inviteRepositoryProvider.overrideWithValue(invites),
          portalRepositoryProvider.overrideWithValue(FakePortalRepository()),
          connectivityServiceProvider.overrideWithValue(
            FakeConnectivityService(),
          ),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();

    expect(find.text('Your Projects'), findsOneWidget);
    expect(find.text('DevHub Stakeholder Portal'), findsOneWidget);
    expect(find.text('Acme Portal'), findsOneWidget);
    expect(find.text('Workspace Admin'), findsOneWidget);
    expect(find.text('40%'), findsOneWidget);
    expect(find.text('Beta'), findsOneWidget);
    expect(find.text('Invitations'), findsOneWidget);

    await tester.tap(find.byTooltip('Account'));
    await tester.pumpAndSettle();
    expect(find.text('client@example.com'), findsOneWidget);
    expect(find.text('Log out'), findsOneWidget);
  });
}
