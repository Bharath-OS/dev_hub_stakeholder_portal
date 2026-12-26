import 'package:dev_hub_stakeholder_portal/core/router/routes.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/providers/session_notifier.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('session defaults are unauthenticated', () {
    const session = SessionState(
      isBootstrapped: true,
      authUser: null,
      invites: [],
      invitesLoaded: false,
      selectedWorkspaceId: null,
      isSigningIn: false,
      errorMessage: null,
    );
    expect(session.isAuthenticated, false);
    expect(AppRoutes.root, '/');
    expect(AppRoutes.login, '/login');
    expect(AppRoutes.home, '/home');
    expect(
      AppRoutes.inviteLink(
        workspaceId: 'ws-1',
        inviteId: 'stakeholder-1',
        inviteToken: 'abc',
      ),
      contains('token=abc'),
    );
  });
}
