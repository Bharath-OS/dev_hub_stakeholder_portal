import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub_stakeholder_portal/core/error/failures.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/data/datasources/invite_remote_data_source.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/data/models/workspace_invite_model.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/data/repositories/invite_repository_impl.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/invite_status.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeInviteRemote implements InviteRemoteDataSource {
  _FakeInviteRemote({this.invite, this.getError, this.respondError});

  final WorkspaceInviteModel? invite;
  final Object? getError;
  final Object? respondError;

  @override
  Future<List<WorkspaceInviteModel>> listForEmail(String email) async =>
      invite == null ? const [] : [invite!];

  @override
  Future<WorkspaceInviteModel?> getInvite({
    required String workspaceId,
    required String inviteId,
  }) async {
    final error = getError;
    if (error != null) throw error;
    return invite;
  }

  @override
  Future<WorkspaceInviteModel> respond({
    required String workspaceId,
    required String inviteId,
    required InviteStatus status,
    required String linkedAuthUid,
  }) async {
    final error = respondError;
    if (error != null) throw error;
    final current = invite;
    if (current == null) {
      throw StateError('Invitation not found');
    }
    return current;
  }

  @override
  Future<void> ensureReportAccess(WorkspaceInviteModel invite) async {}
}

/// Firebase-like error whose [code] is set, used when mapping must not depend
/// only on a generic permission sentence.
class _CodedRemoteError implements Exception {
  _CodedRemoteError({required this.code, required this.message});

  final String code;
  final String message;

  @override
  String toString() => message;
}

WorkspaceInviteModel _invite() {
  return const WorkspaceInviteModel(
    id: 'stakeholder-ws-1',
    workspaceId: 'ws-1',
    workspaceName: 'Acme Portal',
    email: 'client@example.com',
    inviteToken: 'token-ws-1',
    status: InviteStatus.pending,
    invitedBy: 'admin-1',
  );
}

void main() {
  const loadPermissionMessage =
      'This invitation could not be loaded. Sign in with the invited Google account, or ask the project admin to confirm the invite.';
  const updatePermissionMessage =
      'This invitation could not be updated. Sign in with the invited Google account and try again.';

  test('GET permission-denied maps to unauthorized, not not-found', () async {
    final repo = InviteRepositoryImpl(
      _FakeInviteRemote(
        getError: FirebaseException(
          plugin: 'cloud_firestore',
          code: 'permission-denied',
          message: 'Missing or insufficient permissions.',
        ),
      ),
    );

    final result = await repo.getInvite(
      workspaceId: 'ws-1',
      inviteId: 'stakeholder-ws-1',
    );

    expect(result.isLeft(), isTrue);
    result.fold((failure) {
      expect(failure, isA<UnauthorizedFailure>());
      expect(failure, isNot(isA<NotFoundFailure>()));
      expect(failure.message, loadPermissionMessage);
      expect(failure.message, isNot(contains('not found')));
    }, (_) => fail('expected permission-denied mapping'));
  });

  test(
    'GET permission-denied from a Firebase-like exception string is unauthorized',
    () async {
      final repo = InviteRepositoryImpl(
        _FakeInviteRemote(
          getError: Exception(
            '[cloud_firestore/permission-denied] Missing or insufficient permissions.',
          ),
        ),
      );

      final result = await repo.getInvite(
        workspaceId: 'ws-1',
        inviteId: 'stakeholder-ws-1',
      );

      expect(result.isLeft(), isTrue);
      result.fold((failure) {
        expect(failure, isA<UnauthorizedFailure>());
        expect(failure.message, loadPermissionMessage);
      }, (_) => fail('expected permission-denied mapping'));
    },
  );

  test(
    'GET permission-denied is mapped from error code even when the message is generic',
    () async {
      final repo = InviteRepositoryImpl(
        _FakeInviteRemote(
          getError: _CodedRemoteError(
            code: 'permission-denied',
            message: 'Missing or insufficient permissions.',
          ),
        ),
      );

      final result = await repo.getInvite(
        workspaceId: 'ws-1',
        inviteId: 'stakeholder-ws-1',
      );

      expect(result.isLeft(), isTrue);
      result.fold((failure) {
        expect(
          failure,
          isA<UnauthorizedFailure>(),
          reason:
              'permission-denied must be recognized from the error code, not only by searching a Firebase toString()',
        );
        expect(failure, isNot(isA<NotFoundFailure>()));
        expect(failure.message, loadPermissionMessage);
      }, (_) => fail('expected permission-denied mapping'));
    },
  );

  test('missing invite document returns not found', () async {
    final repo = InviteRepositoryImpl(_FakeInviteRemote());

    final result = await repo.getInvite(
      workspaceId: 'ws-1',
      inviteId: 'missing',
    );

    expect(result.isLeft(), isTrue);
    result.fold((failure) {
      expect(failure, isA<NotFoundFailure>());
      expect(failure, isNot(isA<UnauthorizedFailure>()));
      expect(failure.message.toLowerCase(), contains('not found'));
      expect(failure.message, isNot(loadPermissionMessage));
    }, (_) => fail('expected not found'));
  });

  test('GET not-found is distinguished from permission-denied', () async {
    final repo = InviteRepositoryImpl(
      _FakeInviteRemote(
        getError: FirebaseException(
          plugin: 'cloud_firestore',
          code: 'not-found',
          message: 'No document to update',
        ),
      ),
    );

    final result = await repo.getInvite(
      workspaceId: 'ws-1',
      inviteId: 'stakeholder-ws-1',
    );

    expect(result.isLeft(), isTrue);
    result.fold((failure) {
      expect(
        failure,
        isA<NotFoundFailure>(),
        reason:
            'not-found must not collapse into the permission-denied load path',
      );
      expect(failure, isNot(isA<UnauthorizedFailure>()));
      expect(failure.message, isNot(loadPermissionMessage));
    }, (_) => fail('expected not-found mapping'));
  });

  test(
    'GET not-found from a Firebase-like exception string returns not found',
    () async {
      final repo = InviteRepositoryImpl(
        _FakeInviteRemote(
          getError: Exception(
            '[cloud_firestore/not-found] No document to update',
          ),
        ),
      );

      final result = await repo.getInvite(
        workspaceId: 'ws-1',
        inviteId: 'stakeholder-ws-1',
      );

      expect(result.isLeft(), isTrue);
      result.fold((failure) {
        expect(failure, isA<NotFoundFailure>());
        expect(failure.message, isNot(loadPermissionMessage));
      }, (_) => fail('expected not-found mapping'));
    },
  );

  test(
    'respond permission-denied uses the update message, not the load message',
    () async {
      final repo = InviteRepositoryImpl(
        _FakeInviteRemote(
          invite: _invite(),
          respondError: FirebaseException(
            plugin: 'cloud_firestore',
            code: 'permission-denied',
            message: 'Missing or insufficient permissions.',
          ),
        ),
      );

      final result = await repo.respond(
        workspaceId: 'ws-1',
        inviteId: 'stakeholder-ws-1',
        status: InviteStatus.accepted,
        linkedAuthUid: 'uid-1',
      );

      expect(result.isLeft(), isTrue);
      result.fold((failure) {
        expect(failure, isA<UnauthorizedFailure>());
        expect(failure.message, updatePermissionMessage);
        expect(failure.message, isNot(loadPermissionMessage));
        expect(failure.message, isNot(contains('could not be loaded')));
      }, (_) => fail('expected respond permission-denied mapping'));
    },
  );
}
