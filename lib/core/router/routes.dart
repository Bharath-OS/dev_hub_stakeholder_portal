class AppRoutes {
  AppRoutes._();

  static const login = '/login';
  static const noAccess = '/no-access';
  static const loggedOut = '/logged-out';
  static const portal = '/portal';
  static String portalWorkspace(String workspaceId) => '/portal/$workspaceId';
}