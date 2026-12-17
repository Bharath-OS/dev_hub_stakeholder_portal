import 'package:dev_hub_stakeholder_portal/features/auth/presentation/providers/session_notifier.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('project picker flag clears after selection helper', () {
    const initial = SessionState(
      isBootstrapped: true,
      authUser: null,
      stakeholder: null,
      selectedWorkspaceId: null,
      shouldShowProjectPicker: true,
      isSigningIn: false,
      errorMessage: null,
    );

    final cleared = initial.copyWith(
      selectedWorkspaceId: 'ws-2',
      clearPicker: true,
    );

    expect(cleared.shouldShowProjectPicker, false);
    expect(cleared.selectedWorkspaceId, 'ws-2');
  });
}