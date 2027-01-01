import 'package:dev_hub_stakeholder_portal/core/error/failures.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/entities/auth_user.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/invite_status.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/workspace_invite.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/usecases/accept_invite.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/usecases/resolve_invite_link.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../fakes/fake_invite_repository.dart';

const _user = AuthUser(
  uid: 'uid-1',
  email: 'client@example.com',
  displayName: 'Client',
  photoUrl: '',
  emailVerified: true,
);

const _unverifiedUser = AuthUser(
  uid: 'uid-1',
  email: 'client@example.com',
  displayName: 'Client',
  photoUrl: '',
  emailVerified: false,
);

const _otherUser = AuthUser(
  uid: 'uid-2',
  email: 'other@example.com',
  displayName: 'Other',
  photoUrl: '',
  emailVerified: true,
);

const _invalidLinkMessage = 'This invitation link is invalid or has expired.';
const _genericPermissionMessage =
    'This invitation could not be loaded. Sign in with the invited Google account, or ask the project admin to confirm the invite.';

WorkspaceInvite _invite({
  InviteStatus status = InviteStatus.pending,
  String? linkedAuthUid,
}) {
  return WorkspaceInvite(
    id: 'stakeholder-ws-1',
    workspaceId: 'ws-1',
    workspaceName: 'Acme Portal',
    email: 'client@example.com',
    inviteToken: 'token-ws-1',
    status: status,
    invitedBy: 'admin-1',
    linkedAuthUid: linkedAuthUid,
  );
}

void _expectInvalidLink(dynamic result) {
  expect(result.isLeft(), isTrue);
  result.fold((failure) {
    expect(failure, isA<ValidationFailure>());
    expect(failure.message, _invalidLinkMessage);
    expect(failure.message, isNot(_genericPermissionMessage));
    expect(failure.message.toLowerCase(), isNot(contains('permission')));
  }, (_) => fail('expected invalid or expired invitation link'));
}

void main() {
  test('empty workspaceId is an invalid or expired invitation link', () async {
    final repo = FakeInviteRepository(invites: [_invite()]);
    final result = await ResolveInviteLink(repo)(
      user: _user,
      workspaceId: '',
      inviteId: 'stakeholder-ws-1',
      inviteToken: 'token-ws-1',
    );
    _expectInvalidLink(result);
  });

  test('empty inviteId is an invalid or expired invitation link', () async {
    final repo = FakeInviteRepository(invites: [_invite()]);
    final result = await ResolveInviteLink(repo)(
      user: _user,
      workspaceId: 'ws-1',
      inviteId: '   ',
      inviteToken: 'token-ws-1',
    );
    _expectInvalidLink(result);
  });

  test('empty token is an invalid or expired invitation link', () async {
    final repo = FakeInviteRepository(invites: [_invite()]);
    final result = await ResolveInviteLink(repo)(
      user: _user,
      workspaceId: 'ws-1',
      inviteId: 'stakeholder-ws-1',
      inviteToken: '',
    );
    _expectInvalidLink(result);
  });

  test(
    'token mismatch is invalid or expired, not a generic permission message',
    () async {
      final repo = FakeInviteRepository(invites: [_invite()]);
      final result = await ResolveInviteLink(repo)(
        user: _user,
        workspaceId: 'ws-1',
        inviteId: 'stakeholder-ws-1',
        inviteToken: 'wrong-token',
      );
      _expectInvalidLink(result);
    },
  );

  test(
    'matching tokens do not expire by age when the invite doc is readable',
    () async {
      // Tokens have no age-based expiry. An old but matching token still
      // resolves if the stakeholder doc can be read.
      final repo = FakeInviteRepository(invites: [_invite()]);
      final result = await ResolveInviteLink(repo)(
        user: _user,
        workspaceId: 'ws-1',
        inviteId: 'stakeholder-ws-1',
        inviteToken: 'token-ws-1',
      );

      expect(result.isRight(), isTrue);
      result.fold(
        (failure) =>
            fail('old matching token must still resolve: ${failure.message}'),
        (invite) {
          expect(invite.workspaceName, 'Acme Portal');
          expect(invite.inviteToken, 'token-ws-1');
        },
      );
    },
  );

  test(
    'already accepted invite with matching token and identity resolves',
    () async {
      final repo = FakeInviteRepository(
        invites: [
          _invite(status: InviteStatus.accepted, linkedAuthUid: _user.uid),
        ],
      );
      final result = await ResolveInviteLink(repo)(
        user: _user,
        workspaceId: 'ws-1',
        inviteId: 'stakeholder-ws-1',
        inviteToken: 'token-ws-1',
      );

      expect(result.isRight(), isTrue);
      result.fold(
        (failure) => fail('accepted invite must resolve: ${failure.message}'),
        (invite) {
          expect(invite.status, InviteStatus.accepted);
          expect(invite.workspaceId, 'ws-1');
          expect(invite.linkedAuthUid, _user.uid);
        },
      );
    },
  );

  test('unverified email cannot resolve an invite link', () async {
    final repo = FakeInviteRepository(invites: [_invite()]);
    final result = await ResolveInviteLink(repo)(
      user: _unverifiedUser,
      workspaceId: 'ws-1',
      inviteId: 'stakeholder-ws-1',
      inviteToken: 'token-ws-1',
    );

    expect(result.isLeft(), isTrue);
    result.fold((failure) {
      expect(failure, isA<UnauthorizedFailure>());
      expect(failure.message.toLowerCase(), contains('verify'));
    }, (_) => fail('unverified email must not resolve'));
  });

  test(
    'AcceptInvite without a token still requires the matching email',
    () async {
      final repo = FakeInviteRepository(invites: [_invite()]);
      final result = await AcceptInvite(repo)(
        user: _otherUser,
        workspaceId: 'ws-1',
        inviteId: 'stakeholder-ws-1',
      );

      expect(result.isLeft(), isTrue);
      result.fold((failure) {
        expect(failure, isA<UnauthorizedFailure>());
        expect(
          failure.message,
          'Switch to client@example.com to respond to this invitation.',
        );
      }, (_) => fail('tokenless accept must reject a different email'));
      expect(repo.invites.single.status, InviteStatus.pending);
    },
  );

  test('AcceptInvite without a token fails for an unverified email', () async {
    final repo = FakeInviteRepository(invites: [_invite()]);
    final result = await AcceptInvite(repo)(
      user: _unverifiedUser,
      workspaceId: 'ws-1',
      inviteId: 'stakeholder-ws-1',
    );

    expect(result.isLeft(), isTrue);
    result.fold((failure) {
      expect(failure, isA<UnauthorizedFailure>());
      expect(failure.message.toLowerCase(), contains('verify'));
    }, (_) => fail('unverified email must not accept without a token'));
    expect(repo.invites.single.status, InviteStatus.pending);
    expect(repo.invites.single.linkedAuthUid, isNull);
  });
}
