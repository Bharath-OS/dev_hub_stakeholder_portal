import 'package:dev_hub_stakeholder_portal/core/di/providers.dart';
import 'package:dev_hub_stakeholder_portal/core/error/failures.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/entities/auth_user.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/usecases/sign_in_with_google.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/usecases/sign_out.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/providers/session_notifier.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/invite_status.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/workspace_invite.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../fakes/fake_invite_repository.dart';
import '../../../fakes/fake_repositories.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const user = AuthUser(
    uid: 'uid-1',
    email: 'client@example.com',
    displayName: 'Client',
    photoUrl: '',
    emailVerified: true,
  );

  test('failed invite refresh keeps the projects already loaded', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final auth = FakeAuthRepository(user: user);
    final invites = _FailingRefreshRepository(
      invites: [
        const WorkspaceInvite(
          id: 'stakeholder-1',
          workspaceId: 'ws-1',
          workspaceName: 'Acme',
          email: 'client@example.com',
          inviteToken: 'token-1',
          status: InviteStatus.accepted,
          invitedBy: 'admin',
          linkedAuthUid: 'uid-1',
        ),
      ],
    );

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        authRepositoryProvider.overrideWithValue(auth),
        signInWithGoogleProvider.overrideWithValue(SignInWithGoogle(auth)),
        signOutProvider.overrideWithValue(SignOut(auth)),
        inviteRepositoryProvider.overrideWithValue(invites),
      ],
    );
    addTearDown(container.dispose);

    final notifier = container.read(sessionNotifierProvider.notifier);
    await notifier.bootstrap();
    expect(container.read(sessionNotifierProvider).acceptedWorkspaceIds, [
      'ws-1',
    ]);

    invites.fail = true;
    await notifier.refreshInvites();

    final state = container.read(sessionNotifierProvider);
    expect(state.acceptedWorkspaceIds, ['ws-1']);
    expect(state.errorMessage, 'temporary failure');
  });
}

class _FailingRefreshRepository extends FakeInviteRepository {
  _FailingRefreshRepository({super.invites});

  bool fail = false;

  @override
  Future<Either<Failure, List<WorkspaceInvite>>> listForEmail(
    String email,
  ) async {
    if (fail) return left(const ServerFailure('temporary failure'));
    return super.listForEmail(email);
  }
}
