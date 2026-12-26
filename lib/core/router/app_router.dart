import 'package:dev_hub_stakeholder_portal/core/router/routes.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/providers/session_notifier.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/screens/landing_screen.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/screens/login_screen.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/screens/logged_out_screen.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/screens/unauthorized_screen.dart';
import 'package:dev_hub_stakeholder_portal/features/home/presentation/screens/home_screen.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/presentation/screens/invite_screen.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/presentation/screens/portal_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class RouterRefresh extends ChangeNotifier {
  void refresh() => notifyListeners();
}

final routerRefreshProvider = Provider<RouterRefresh>((ref) {
  final refresh = RouterRefresh();
  ref.listen(sessionNotifierProvider, (_, _) => refresh.refresh());
  ref.onDispose(refresh.dispose);
  return refresh;
});

final goRouterProvider = Provider<GoRouter>((ref) {
  final refresh = ref.watch(routerRefreshProvider);

  return GoRouter(
    initialLocation: AppRoutes.root,
    refreshListenable: refresh,
    redirect: (context, state) {
      final session = ref.read(sessionNotifierProvider);
      final path = state.matchedLocation;

      if (!session.isBootstrapped) return null;

      if (!session.isAuthenticated) {
        if (path == AppRoutes.root ||
            path == AppRoutes.login ||
            path == AppRoutes.loggedOut) {
          return null;
        }
        final returnUrl = state.uri.toString();
        return AppRoutes.loginWithRedirect(returnUrl);
      }

      if (!session.invitesLoaded) return null;

      if (session.invites.isEmpty && path != AppRoutes.noAccess) {
        // Invite links can still be opened; the screen explains a mismatch.
        if (path == AppRoutes.invite) return null;
        return AppRoutes.noAccess;
      }

      if (path == AppRoutes.root ||
          path == AppRoutes.login ||
          path == AppRoutes.loggedOut ||
          path == AppRoutes.noAccess) {
        final redirect = state.uri.queryParameters['redirect'];
        if (redirect != null &&
            redirect.startsWith('/') &&
            !redirect.startsWith('//')) {
          return redirect;
        }
        return AppRoutes.home;
      }

      if (path.startsWith('${AppRoutes.portal}/')) {
        final workspaceId = state.pathParameters['workspaceId'];
        if (workspaceId == null || !session.hasAccepted(workspaceId)) {
          return AppRoutes.home;
        }
      }

      if (path == AppRoutes.portal) {
        return AppRoutes.home;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.root,
        builder: (context, state) => const LandingScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.noAccess,
        builder: (context, state) => const UnauthorizedScreen(),
      ),
      GoRoute(
        path: AppRoutes.loggedOut,
        builder: (context, state) => const LoggedOutScreen(),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.invite,
        builder: (context, state) => InviteScreen(
          workspaceId: state.uri.queryParameters['workspaceId'] ?? '',
          inviteId: state.uri.queryParameters['inviteId'] ?? '',
          inviteToken:
              state.uri.queryParameters['token'] ??
              state.uri.queryParameters['inviteToken'] ??
              '',
        ),
      ),
      GoRoute(
        path: AppRoutes.portal,
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '${AppRoutes.portal}/:workspaceId',
        builder: (context, state) =>
            PortalScreen(workspaceId: state.pathParameters['workspaceId']),
      ),
    ],
  );
});
