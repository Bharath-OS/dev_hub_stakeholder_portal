/// Helpers for invite return URLs preserved on the login screen.
///
/// Stakeholder invite docs are not readable before sign-in under the current
/// Firestore rules (`isInviteeDoc` requires auth + matching email). The login
/// screen therefore shows invite-aware copy from the redirect path alone, not
/// workspace names or inviter details.
class InviteRedirect {
  InviteRedirect._();

  static Uri? _uri(String? redirect) {
    if (redirect == null || redirect.isEmpty) return null;
    final uri = Uri.tryParse(redirect);
    if (uri == null || !uri.path.startsWith('/invite')) return null;
    return uri;
  }

  static bool isInvitePath(String? redirect) => _uri(redirect) != null;

  static String? workspaceId(String? redirect) =>
      _uri(redirect)?.queryParameters['workspaceId'];

  static String? inviteId(String? redirect) =>
      _uri(redirect)?.queryParameters['inviteId'];

  static String? token(String? redirect) =>
      _uri(redirect)?.queryParameters['token'] ??
      _uri(redirect)?.queryParameters['inviteToken'];

  static String loginHelperCopy(String? redirect) {
    if (isInvitePath(redirect)) {
      return 'Sign in with the email that received the invite to view it.';
    }
    return 'Sign in with Google to view projects shared with you.';
  }

  static String loginTitle(String? redirect) {
    if (isInvitePath(redirect)) {
      return 'You have a project invitation';
    }
    return 'DevHub Stakeholder Portal';
  }
}
