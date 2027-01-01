import 'package:dev_hub_stakeholder_portal/app.dart';
import 'package:dev_hub_stakeholder_portal/core/di/providers.dart';
import 'package:dev_hub_stakeholder_portal/core/network/connectivity_service.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/entities/auth_user.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/usecases/sign_in_with_google.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/usecases/sign_out.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/invite_status.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/workspace_invite.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fakes/fake_invite_repository.dart';
import '../fakes/fake_repositories.dart';

const testUser = AuthUser(
  uid: 'uid-1',
  email: 'client@example.com',
  displayName: 'Client',
  photoUrl: '',
  emailVerified: true,
);

const otherUser = AuthUser(
  uid: 'uid-2',
  email: 'other@example.com',
  displayName: 'Other',
  photoUrl: '',
  emailVerified: true,
);

WorkspaceInvite testInvite({
  String id = 'stakeholder-ws-1',
  String workspaceId = 'ws-1',
  String name = 'Acme Portal',
  String email = 'client@example.com',
  String token = 'token-ws-1',
  InviteStatus status = InviteStatus.pending,
  String? linkedAuthUid,
}) {
  return WorkspaceInvite(
    id: id,
    workspaceId: workspaceId,
    workspaceName: name,
    email: email,
    inviteToken: token,
    status: status,
    invitedBy: 'admin-1',
    linkedAuthUid: linkedAuthUid,
  );
}

Future<SharedPreferences> mockPrefs() async {
  SharedPreferences.setMockInitialValues({});
  return SharedPreferences.getInstance();
}

// Riverpod 3 does not export Override as a public type in this project.
// ignore: strict_top_level_inference
portalOverrides({
  required SharedPreferences prefs,
  required FakeAuthRepository auth,
  FakeInviteRepository? invites,
  FakePortalRepository? portal,
  FakeConnectivityService? connectivity,
}) {
  return [
    sharedPreferencesProvider.overrideWithValue(prefs),
    authRepositoryProvider.overrideWithValue(auth),
    signInWithGoogleProvider.overrideWithValue(SignInWithGoogle(auth)),
    signOutProvider.overrideWithValue(SignOut(auth)),
    inviteRepositoryProvider.overrideWithValue(
      invites ?? FakeInviteRepository(),
    ),
    portalRepositoryProvider.overrideWithValue(
      portal ?? FakePortalRepository(),
    ),
    connectivityServiceProvider.overrideWithValue(
      connectivity ?? FakeConnectivityService(),
    ),
  ];
}

Future<void> pumpPortalApp(
  WidgetTester tester, {
  required SharedPreferences prefs,
  required FakeAuthRepository auth,
  FakeInviteRepository? invites,
  FakePortalRepository? portal,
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
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pumpAndSettle();
}

Future<void> setSurface(WidgetTester tester, Size size) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
}
