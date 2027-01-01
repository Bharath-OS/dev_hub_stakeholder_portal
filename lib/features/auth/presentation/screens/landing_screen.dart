import 'package:dev_hub_stakeholder_portal/core/constants/app_colors.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_layout.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_spacing.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_text_styles.dart';
import 'package:dev_hub_stakeholder_portal/core/router/routes.dart';
import 'package:dev_hub_stakeholder_portal/core/widgets/devhub_logo.dart';
import 'package:dev_hub_stakeholder_portal/core/widgets/portal_widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class LandingScreen extends StatelessWidget {
  const LandingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isMobile =
        MediaQuery.sizeOf(context).width < AppLayout.mobileBreakpoint;
    final padding = ResponsiveLayout.pagePadding(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Stack(
          children: [
            if (!isMobile)
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: AppColors.softAccentGradient,
                ),
                child: SizedBox.expand(),
              ),
            LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: EdgeInsets.all(padding),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - padding * 2,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const DevHubLogo(size: 56),
                            const SizedBox(height: AppSpacing.lg),
                            Text(
                              'DevHub Stakeholder Portal',
                              style: isMobile
                                  ? AppTextStyles.displayMobile
                                  : AppTextStyles.display,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              'A read-only view of project progress for people invited by a workspace admin.',
                              style: AppTextStyles.body.copyWith(
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              'Open the invitation link from your email, or sign in with the Google account that received an invite.',
                              style: AppTextStyles.body.copyWith(
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 28),
                            PrimaryButton(
                              label: 'Sign in with Google',
                              onPressed: () => context.go(AppRoutes.login),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
