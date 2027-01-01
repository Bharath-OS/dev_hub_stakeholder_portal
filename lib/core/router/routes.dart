class AppRoutes {
  AppRoutes._();

  static const root = '/';
  static const login = '/login';
  static const noAccess = '/no-access';
  static const loggedOut = '/logged-out';
  static const home = '/home';
  static const invite = '/invite';
  static const portal = '/portal';

  static String portalWorkspace(String workspaceId) => '/portal/$workspaceId';

  static String inviteLink({
    required String workspaceId,
    required String inviteId,
    required String inviteToken,
  }) {
    return Uri(
      path: invite,
      queryParameters: {
        'workspaceId': workspaceId,
        'inviteId': inviteId,
        'token': inviteToken,
      },
    ).toString();
  }

  static String loginWithRedirect(String returnUrl) {
    return Uri(
      path: login,
      queryParameters: {'redirect': returnUrl},
    ).toString();
  }
}
