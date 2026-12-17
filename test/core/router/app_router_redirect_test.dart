import 'package:dev_hub_stakeholder_portal/core/router/routes.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/providers/session_notifier.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('session defaults are unauthenticated', () {
    const session = SessionState(
      isBootstrapped: true,
      authUser: null,
      stakeholder: null,
      selectedWorkspaceId: null,
      shouldShowProjectPicker: false,
      isSigningIn: false,
      errorMessage: null,
    );
    expect(session.isAuthenticated, false);
    expect(AppRoutes.login, '/login');
  });
}