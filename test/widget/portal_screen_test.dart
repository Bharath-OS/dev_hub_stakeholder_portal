import 'package:dev_hub_stakeholder_portal/core/di/providers.dart';
import 'package:dev_hub_stakeholder_portal/core/network/connectivity_service.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/entities/auth_user.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/usecases/sign_in_with_google.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/usecases/sign_out.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/invite_status.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/workspace_invite.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/presentation/screens/portal_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fakes/fake_invite_repository.dart';
import '../fakes/fake_repositories.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('portal shows loading instead of an empty project on first paint', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    const user = AuthUser(
      uid: 'uid-1',
      email: 'client@example.com',
      displayName: 'Client',
      photoUrl: '',
      emailVerified: true,
    );

    final auth = FakeAuthRepository(user: user);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(auth),
          signInWithGoogleProvider.overrideWithValue(SignInWithGoogle(auth)),
          signOutProvider.overrideWithValue(SignOut(auth)),
          inviteRepositoryProvider.overrideWithValue(
            FakeInviteRepository(
              invites: const [
                WorkspaceInvite(
                  id: 'stakeholder-ws-1',
                  workspaceId: 'ws-1',
                  workspaceName: 'Acme Portal',
                  email: 'client@example.com',
                  inviteToken: 'token-ws-1',
                  status: InviteStatus.accepted,
                  invitedBy: 'admin-1',
                  linkedAuthUid: 'uid-1',
                ),
              ],
            ),
          ),
          portalRepositoryProvider.overrideWithValue(
            FakePortalRepository(portalData: samplePortalData()),
          ),
          connectivityServiceProvider.overrideWithValue(
            FakeConnectivityService(),
          ),
        ],
        child: const MaterialApp(home: PortalScreen(workspaceId: 'ws-1')),
      ),
    );

    await tester.pump();
    expect(find.text('No projects shared yet'), findsNothing);

    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();
    expect(find.text('Acme Portal'), findsWidgets);
    expect(find.text('Open'), findsOneWidget);
    expect(find.text('Features (1)'), findsOneWidget);
    expect(find.byTooltip('Refresh'), findsOneWidget);
    expect(find.text('Includes 50% credit for in-review'), findsOneWidget);
  });
}
