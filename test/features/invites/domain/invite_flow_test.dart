import 'package:dev_hub_stakeholder_portal/core/error/failures.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/entities/auth_user.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/invite_status.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/workspace_invite.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/invite_access.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/usecases/accept_invite.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/usecases/decline_invite.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/usecases/resolve_invite_link.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../fakes/fake_invite_repository.dart';

void main() {
  const user = AuthUser(
    uid: 'uid-1',
    email: 'client@example.com',
    displayName: 'Client',
    photoUrl: '',
    emailVerified: true,
  );

  WorkspaceInvite pendingInvite({
    String email = 'client@example.com',
    String token = 'token-1',
    InviteStatus status = InviteStatus.pending,
  }) {
    return WorkspaceInvite(
      id: 'stakeholder-1',
      workspaceId: 'ws-1',
      workspaceName: 'Acme Portal',
      email: email,
      inviteToken: token,
      status: status,
      invitedBy: 'admin-1',
    );
  }

  test('pending invite cannot read workspace progress', () {
    expect(
      InviteAccess.canReadProgress(
        invite: pendingInvite(),
        signedInEmail: user.email,
      ),
      isFalse,
    );
  });

  test('accepted invite without a linked auth uid cannot read progress', () {
    expect(
      InviteAccess.canReadProgress(
        invite: pendingInvite(status: InviteStatus.accepted),
        signedInEmail: 'Client@Example.com',
      ),
      isFalse,
    );
  });

  test('accepted invite bound to this account can read progress', () {
    expect(
      InviteAccess.canReadProgress(
        invite: pendingInvite(
          status: InviteStatus.accepted,
        ).copyWith(linkedAuthUid: user.uid),
        signedInEmail: 'Client@Example.com',
        signedInUid: user.uid,
      ),
      isTrue,
    );
  });

  test('resolve link rejects a different Google account', () async {
    final repo = FakeInviteRepository(invites: [pendingInvite()]);
    final result = await ResolveInviteLink(repo)(
      user: const AuthUser(
        uid: 'uid-2',
        email: 'other@example.com',
        displayName: 'Other',
        photoUrl: '',
        emailVerified: true,
      ),
      workspaceId: 'ws-1',
      inviteId: 'stakeholder-1',
      inviteToken: 'token-1',
    );

    expect(result.isLeft(), isTrue);
    result.fold((failure) {
      expect(failure, isA<UnauthorizedFailure>());
      expect(
        failure.message,
        'Switch to client@example.com to respond to this invitation.',
      );
    }, (_) => fail('expected failure'));
  });

  test('resolve link rejects a mismatched token', () async {
    final repo = FakeInviteRepository(invites: [pendingInvite()]);
    final result = await ResolveInviteLink(repo)(
      user: user,
      workspaceId: 'ws-1',
      inviteId: 'stakeholder-1',
      inviteToken: 'wrong-token',
    );

    expect(result.isLeft(), isTrue);
  });

  test('accept sets status accepted for the matching pending invite', () async {
    final repo = FakeInviteRepository(invites: [pendingInvite()]);
    final result = await AcceptInvite(repo)(
      user: user,
      workspaceId: 'ws-1',
      inviteId: 'stakeholder-1',
      inviteToken: 'token-1',
    );

    expect(result.isRight(), isTrue);
    result.fold((_) => fail('expected success'), (invite) {
      expect(invite.status, InviteStatus.accepted);
      expect(invite.linkedAuthUid, 'uid-1');
    });
    expect(
      InviteAccess.canReadProgress(
        invite: repo.invites.single,
        signedInEmail: user.email,
        signedInUid: user.uid,
      ),
      isTrue,
    );
  });

  test(
    'decline sets status rejected and does not grant progress access',
    () async {
      final repo = FakeInviteRepository(invites: [pendingInvite()]);
      final result = await DeclineInvite(repo)(
        user: user,
        workspaceId: 'ws-1',
        inviteId: 'stakeholder-1',
        inviteToken: 'token-1',
      );

      expect(result.isRight(), isTrue);
      expect(repo.invites.single.status, InviteStatus.rejected);
      expect(
        InviteAccess.canReadProgress(
          invite: repo.invites.single,
          signedInEmail: user.email,
        ),
        isFalse,
      );
    },
  );

  test('home lists accepted projects and pending invites only', () {
    final invites = [
      pendingInvite(
        status: InviteStatus.accepted,
      ).copyWith(linkedAuthUid: user.uid),
      WorkspaceInvite(
        id: 'stakeholder-2',
        workspaceId: 'ws-2',
        workspaceName: 'Beta',
        email: 'client@example.com',
        inviteToken: 'token-2',
        status: InviteStatus.pending,
        invitedBy: 'admin-1',
      ),
      WorkspaceInvite(
        id: 'stakeholder-3',
        workspaceId: 'ws-3',
        workspaceName: 'Gamma',
        email: 'client@example.com',
        inviteToken: 'token-3',
        status: InviteStatus.rejected,
        invitedBy: 'admin-1',
      ),
    ];

    expect(
      InviteAccess.acceptedWorkspaceIds(
        invites,
        signedInEmail: user.email,
        signedInUid: user.uid,
      ),
      ['ws-1'],
    );
    expect(InviteAccess.pendingInvites(invites).map((i) => i.workspaceId), [
      'ws-2',
    ]);
  });

  test('accepted invite bound to another uid cannot read progress', () {
    expect(
      InviteAccess.canReadProgress(
        invite: pendingInvite(
          status: InviteStatus.accepted,
        ).copyWith(linkedAuthUid: 'uid-other'),
        signedInEmail: user.email,
        signedInUid: user.uid,
      ),
      isFalse,
    );
  });

  test('empty token does not match', () {
    expect(InviteAccess.tokensMatch('', ''), isFalse);
    expect(InviteAccess.tokensMatch('token-1', 'token-1'), isTrue);
  });
}
