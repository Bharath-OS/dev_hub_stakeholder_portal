import 'package:dev_hub_stakeholder_portal/core/constants/app_colors.dart';
import 'package:dev_hub_stakeholder_portal/core/router/routes.dart';
import 'package:dev_hub_stakeholder_portal/core/widgets/portal_widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class LoggedOutScreen extends StatelessWidget {
  const LoggedOutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: StateView(
                  icon: Icons.check_circle_outline,
                  title: "You're signed out",
                  message: 'Sign in again to view your projects.',
                  actionLabel: 'Sign in again',
                  onAction: () => context.go(AppRoutes.login),
                  iconBackground: AppColors.successContainer,
                  iconColor: AppColors.onSuccessContainer,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
