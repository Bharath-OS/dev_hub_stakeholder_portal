import 'package:dev_hub_stakeholder_portal/core/router/routes.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/providers/session_notifier.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/screens/login_screen.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/screens/logged_out_screen.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/screens/unauthorized_screen.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/presentation/screens/portal_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
    initialLocation: AppRoutes.login,
    refreshListenable: refresh,
    redirect: (context, state) {
      final session = ref.read(sessionNotifierProvider);
      final path = state.matchedLocation;
      final isAuthRoute = path == AppRoutes.login ||
          path == AppRoutes.noAccess ||
          path == AppRoutes.loggedOut;

      if (!session.isBootstrapped) return null;

      if (!session.isAuthenticated) {
        return isAuthRoute && path != AppRoutes.loggedOut
            ? null
            : AppRoutes.login;
      }

      if (session.isAuthenticated && !session.isStakeholderVerified) {
        return path == AppRoutes.noAccess ? null : AppRoutes.noAccess;
      }

      if (session.isAuthenticated &&
          session.isStakeholderVerified &&
          (path == AppRoutes.login || path == AppRoutes.noAccess)) {
        final workspaceId = session.selectedWorkspaceId ??
            (session.stakeholder!.workspaceIds.isNotEmpty
                ? session.stakeholder!.workspaceIds.first
                : null);
        if (workspaceId != null) {
          return AppRoutes.portalWorkspace(workspaceId);
        }
        return AppRoutes.noAccess;
      }

      if (path.startsWith('${AppRoutes.portal}/')) {
        final workspaceId = state.pathParameters['workspaceId'];
        if (workspaceId != null &&
            session.stakeholder != null &&
            !session.stakeholder!.workspaceIds.contains(workspaceId)) {
          final fallback = session.selectedWorkspaceId ??
              session.stakeholder!.workspaceIds.first;
          return AppRoutes.portalWorkspace(fallback);
        }
      }

      if (path == AppRoutes.portal) {
        final workspaceId = session.selectedWorkspaceId ??
            (session.stakeholder?.workspaceIds.isNotEmpty == true
                ? session.stakeholder!.workspaceIds.first
                : null);
        if (workspaceId != null) {
          return AppRoutes.portalWorkspace(workspaceId);
        }
      }

      return null;
    },
    routes: [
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
        path: AppRoutes.portal,
        builder: (context, state) => const PortalScreen(),
      ),
      GoRoute(
        path: '${AppRoutes.portal}/:workspaceId',
        builder: (context, state) => PortalScreen(
          workspaceId: state.pathParameters['workspaceId'],
        ),
      ),
    ],
  );
});