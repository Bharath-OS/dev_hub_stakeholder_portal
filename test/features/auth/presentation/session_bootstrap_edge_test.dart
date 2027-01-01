import 'dart:async';

import 'package:dev_hub_stakeholder_portal/core/di/providers.dart';
import 'package:dev_hub_stakeholder_portal/core/error/failures.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/entities/auth_user.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/repositories/auth_repository.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/usecases/sign_in_with_google.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/usecases/sign_out.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/providers/session_notifier.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/invite_status.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/workspace_invite.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import '../../../fakes/fake_invite_repository.dart';
import '../../../fakes/fake_repositories.dart';
import '../../../support/portal_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const mixedCaseUser = AuthUser(
    uid: 'uid-1',
    email: 'Client@Example.com',
    displayName: 'Client',
    photoUrl: '',
    emailVerified: true,
  );

  const unverifiedUser = AuthUser(
    uid: 'uid-1',
    email: 'client@example.com',
    displayName: 'Client',
    photoUrl: '',
    emailVerified: false,
  );

  WorkspaceInvite acceptedInvite() {
    return testInvite(
      status: InviteStatus.accepted,
      linkedAuthUid: 'uid-1',
    );
  }

  Future<ProviderContainer> containerFor({
    required AuthRepository auth,
    required FakeInviteRepository invites,
  }) async {
    final prefs = await mockPrefs();
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        authRepositoryProvider.overrideWithValue(auth),
        signInWithGoogleProvider.overrideWithValue(
          SignInWithGoogle(auth),
        ),
        signOutProvider.overrideWithValue(SignOut(auth)),
        inviteRepositoryProvider.overrideWithValue(invites),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('after sign-in, invites are loaded for the lowercased email', () async {
    final auth = FakeAuthRepository(user: mixedCaseUser);
    final invites = _RecordingInviteRepository(invites: [acceptedInvite()]);
    final container = await containerFor(auth: auth, invites: invites);

    auth.user = null;
    await container.read(sessionNotifierProvider.notifier).bootstrap();
    auth.user = mixedCaseUser;
    await container.read(sessionNotifierProvider.notifier).signInWithGoogle();

    final state = container.read(sessionNotifierProvider);
    expect(invites.requestedEmails, isNotEmpty);
    expect(invites.requestedEmails.last, 'client@example.com');
    expect(state.invitesLoaded, isTrue);
    expect(state.acceptedWorkspaceIds, ['ws-1']);
  });

  test(
    'unverified email sets invitesLoaded and an error, and does not grant access',
    () async {
      final auth = FakeAuthRepository(user: unverifiedUser);
      final invites = FakeInviteRepository(invites: [acceptedInvite()]);
      final container = await containerFor(auth: auth, invites: invites);

      await container.read(sessionNotifierProvider.notifier).bootstrap();

      final state = container.read(sessionNotifierProvider);
      expect(state.invitesLoaded, isTrue);
      expect(state.errorMessage, isNotNull);
      expect(state.errorMessage, isNotEmpty);
      expect(state.acceptedWorkspaceIds, isEmpty);
      expect(state.hasAccepted('ws-1'), isFalse);
    },
  );

  test(
    'unverified email after sign-in still keeps the verification error',
    () async {
      final auth = FakeAuthRepository();
      final invites = FakeInviteRepository(invites: [acceptedInvite()]);
      final container = await containerFor(auth: auth, invites: invites);

      await container.read(sessionNotifierProvider.notifier).bootstrap();
      auth.user = unverifiedUser;
      await container.read(sessionNotifierProvider.notifier).signInWithGoogle();

      final state = container.read(sessionNotifierProvider);
      expect(state.isAuthenticated, isTrue);
      expect(state.invitesLoaded, isTrue);
      expect(state.errorMessage, isNotNull);
      expect(state.hasAccepted('ws-1'), isFalse);
    },
  );

  test(
    'invite list failure keeps errorMessage and does not pretend the user has projects',
    () async {
      final auth = FakeAuthRepository(user: testUser);
      final invites = _FailingListRepository(
        invites: [acceptedInvite()],
      );
      final container = await containerFor(auth: auth, invites: invites);

      await container.read(sessionNotifierProvider.notifier).bootstrap();

      final state = container.read(sessionNotifierProvider);
      expect(state.errorMessage, 'invite lookup failed');
      expect(state.invites, isEmpty);
      expect(state.acceptedWorkspaceIds, isEmpty);
      expect(state.invitesLoaded, isTrue);
    },
  );

  test(
    'invite list failure after sign-in keeps errorMessage and grants no projects',
    () async {
      final auth = FakeAuthRepository();
      final invites = _FailingListRepository(invites: [acceptedInvite()]);
      final container = await containerFor(auth: auth, invites: invites);

      await container.read(sessionNotifierProvider.notifier).bootstrap();
      auth.user = testUser;
      await container.read(sessionNotifierProvider.notifier).signInWithGoogle();

      final state = container.read(sessionNotifierProvider);
      expect(state.errorMessage, 'invite lookup failed');
      expect(state.acceptedWorkspaceIds, isEmpty);
      expect(state.invites, isEmpty);
    },
  );

  test('refreshInvites reloads the latest invitations', () async {
    final auth = FakeAuthRepository(user: testUser);
    final invites = FakeInviteRepository(invites: [acceptedInvite()]);
    final container = await containerFor(auth: auth, invites: invites);
    final notifier = container.read(sessionNotifierProvider.notifier);

    await notifier.bootstrap();
    expect(container.read(sessionNotifierProvider).invites, hasLength(1));

    invites.invites.add(
      testInvite(
        id: 'stakeholder-ws-2',
        workspaceId: 'ws-2',
        name: 'Beta',
        token: 'token-ws-2',
      ),
    );
    await notifier.refreshInvites();

    final state = container.read(sessionNotifierProvider);
    expect(state.invites.map((invite) => invite.workspaceId), containsAll(['ws-1', 'ws-2']));
    expect(state.pendingInvites.single.workspaceId, 'ws-2');
  });

  test('signed-in restored user is authenticated after bootstrap', () async {
    final auth = FakeAuthRepository(user: testUser);
    final invites = FakeInviteRepository(invites: [acceptedInvite()]);
    final container = await containerFor(auth: auth, invites: invites);

    await container.read(sessionNotifierProvider.notifier).bootstrap();

    final state = container.read(sessionNotifierProvider);
    expect(state.isBootstrapped, isTrue);
    expect(state.isAuthenticated, isTrue);
    expect(state.authUser?.uid, 'uid-1');
    expect(state.acceptedWorkspaceIds, ['ws-1']);
  });

  test(
    'bootstrap timeout restores a signed-in currentUser when the auth stream is silent',
    () async {
      final auth = _SilentAuthRepository(user: testUser);
      final invites = FakeInviteRepository(invites: [acceptedInvite()]);
      final container = await containerFor(auth: auth, invites: invites);

      await container.read(sessionNotifierProvider.notifier).bootstrap();

      final state = container.read(sessionNotifierProvider);
      expect(state.isBootstrapped, isTrue);
      expect(state.isAuthenticated, isTrue);
      expect(state.authUser?.email, 'client@example.com');
      expect(state.acceptedWorkspaceIds, ['ws-1']);
    },
    timeout: const Timeout(Duration(seconds: 15)),
  );

  test(
    'a later auth event recovers a session that timed out signed out',
    () async {
      final auth = _SilentAuthRepository();
      final invites = FakeInviteRepository(invites: [acceptedInvite()]);
      final container = await containerFor(auth: auth, invites: invites);
      final notifier = container.read(sessionNotifierProvider.notifier);

      await notifier.bootstrap();
      expect(container.read(sessionNotifierProvider).isAuthenticated, isFalse);

      auth.emit(testUser);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      final state = container.read(sessionNotifierProvider);
      expect(state.isAuthenticated, isTrue);
      expect(state.acceptedWorkspaceIds, ['ws-1']);
    },
    timeout: const Timeout(Duration(seconds: 15)),
  );
}

class _RecordingInviteRepository extends FakeInviteRepository {
  _RecordingInviteRepository({super.invites});

  final requestedEmails = <String>[];

  @override
  Future<Either<Failure, List<WorkspaceInvite>>> listForEmail(
    String email,
  ) async {
    requestedEmails.add(email);
    return super.listForEmail(email);
  }
}

class _FailingListRepository extends FakeInviteRepository {
  _FailingListRepository({super.invites});

  @override
  Future<Either<Failure, List<WorkspaceInvite>>> listForEmail(
    String email,
  ) async {
    return left(const ServerFailure('invite lookup failed'));
  }
}

class _SilentAuthRepository implements AuthRepository {
  _SilentAuthRepository({this.user});

  AuthUser? user;
  final _controller = StreamController<AuthUser?>.broadcast();

  @override
  Stream<AuthUser?> authStateChanges() => _controller.stream;

  @override
  AuthUser? get currentUser => user;

  void emit(AuthUser? next) {
    user = next;
    _controller.add(next);
  }

  @override
  Future<Either<Failure, AuthUser>> signInWithGoogle() async {
    final signedIn = user ?? testUser;
    emit(signedIn);
    return right(signedIn);
  }

  @override
  Future<Either<Failure, void>> signOut() async {
    emit(null);
    return right(null);
  }
}
