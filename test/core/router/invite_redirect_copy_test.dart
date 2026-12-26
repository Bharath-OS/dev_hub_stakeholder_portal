import 'package:dev_hub_stakeholder_portal/core/router/invite_redirect.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('detects an invite redirect and keeps query params', () {
    final redirect =
        '/invite?workspaceId=ws-1&inviteId=inv-1&token=abc%20token';
    expect(InviteRedirect.isInvitePath(redirect), isTrue);
    expect(InviteRedirect.workspaceId(redirect), 'ws-1');
    expect(InviteRedirect.inviteId(redirect), 'inv-1');
    expect(InviteRedirect.token(redirect), 'abc token');
  });

  test('non-invite redirects stay unmarked', () {
    expect(InviteRedirect.isInvitePath('/home'), isFalse);
    expect(InviteRedirect.isInvitePath(null), isFalse);
    expect(InviteRedirect.isInvitePath('/login?redirect=%2Fhome'), isFalse);
  });

  test('login helper copy is invite-aware without Firestore details', () {
    expect(
      InviteRedirect.loginHelperCopy(
        '/invite?workspaceId=ws-1&inviteId=inv-1&token=abc',
      ),
      'Sign in with the email that received the invite to view it.',
    );
    expect(
      InviteRedirect.loginHelperCopy('/home'),
      'Sign in with Google to view projects shared with you.',
    );
  });
}
