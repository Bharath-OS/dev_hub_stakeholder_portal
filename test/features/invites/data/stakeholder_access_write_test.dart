import 'package:dev_hub_stakeholder_portal/core/error/failures.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/data/datasources/invite_remote_data_source.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/data/models/workspace_invite_model.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/data/repositories/invite_repository_impl.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/invite_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const accepted = WorkspaceInviteModel(
    id: 'stakeholder-ws-1',
    workspaceId: 'ws-1',
    workspaceName: 'Acme Portal',
    email: 'client@example.com',
    inviteToken: 'token-ws-1',
    status: InviteStatus.accepted,
    invitedBy: 'admin-1',
    linkedAuthUid: 'uid-1',
  );

  test(
    'ensureReportAccess with a remote that throws returns Left',
    () async {
      final remote = _FakeInviteRemoteDataSource(
        invites: const [accepted],
        accessError: Exception('permission-denied'),
      );
      final repository = InviteRepositoryImpl(remote);

      final result = await repository.ensureReportAccess(accepted);

      expect(result.isLeft(), isTrue);
      result.fold(
        (failure) {
          expect(failure, isA<Failure>());
          expect(failure.message, isNotEmpty);
        },
        (_) => fail('ensureReportAccess must not treat a write error as success'),
      );
    },
  );

  test(
    'listForEmail maps a remote failure to Left instead of an empty success',
    () async {
      final remote = _FakeInviteRemoteDataSource(
        listError: Exception('permission-denied'),
      );
      final repository = InviteRepositoryImpl(remote);

      final result = await repository.listForEmail('Client@Example.com');

      expect(remote.listedEmails, ['client@example.com']);
      expect(result.isLeft(), isTrue);
    },
  );

  test(
    'listForEmail surfaces an access-write failure instead of treating it as success',
    () async {
      final remote = _FakeInviteRemoteDataSource(
        invites: const [accepted],
        accessError: Exception('permission-denied'),
      );
      final repository = InviteRepositoryImpl(remote);

      final listed = await repository.listForEmail('client@example.com');

      expect(remote.ensureCalls, greaterThan(0));
      expect(listed.isLeft(), isTrue);
      listed.fold(
        (failure) => expect(failure.message, isNotEmpty),
        (invites) => fail(
          'listForEmail returned ${invites.length} invite(s) after StakeholderAccess write failed',
        ),
      );
    },
  );
}

class _FakeInviteRemoteDataSource implements InviteRemoteDataSource {
  _FakeInviteRemoteDataSource({
    this.invites = const [],
    this.listError,
    this.accessError,
  });

  final List<WorkspaceInviteModel> invites;
  final Object? listError;
  final Object? accessError;
  final listedEmails = <String>[];
  int ensureCalls = 0;

  @override
  Future<List<WorkspaceInviteModel>> listForEmail(String email) async {
    listedEmails.add(email);
    if (listError != null) {
      throw listError!;
    }
    return invites;
  }

  @override
  Future<WorkspaceInviteModel?> getInvite({
    required String workspaceId,
    required String inviteId,
  }) async {
    for (final invite in invites) {
      if (invite.workspaceId == workspaceId && invite.id == inviteId) {
        return invite;
      }
    }
    return null;
  }

  @override
  Future<WorkspaceInviteModel> respond({
    required String workspaceId,
    required String inviteId,
    required InviteStatus status,
    required String linkedAuthUid,
  }) async {
    final current = await getInvite(
      workspaceId: workspaceId,
      inviteId: inviteId,
    );
    if (current == null) {
      throw StateError('Invitation not found');
    }
    final updated = WorkspaceInviteModel(
      id: current.id,
      workspaceId: current.workspaceId,
      workspaceName: current.workspaceName,
      email: current.email,
      inviteToken: current.inviteToken,
      status: status,
      invitedBy: current.invitedBy,
      linkedAuthUid: status == InviteStatus.accepted ? linkedAuthUid : null,
    );
    await ensureReportAccess(updated);
    return updated;
  }

  @override
  Future<void> ensureReportAccess(WorkspaceInviteModel invite) async {
    ensureCalls++;
    if (accessError != null) {
      throw accessError!;
    }
  }
}
