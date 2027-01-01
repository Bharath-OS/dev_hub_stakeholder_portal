import 'package:dev_hub_stakeholder_portal/core/constants/app_colors.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_layout.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_text_styles.dart';
import 'package:dev_hub_stakeholder_portal/core/di/providers.dart';
import 'package:dev_hub_stakeholder_portal/core/router/invite_redirect.dart';
import 'package:dev_hub_stakeholder_portal/core/widgets/devhub_logo.dart';
import 'package:dev_hub_stakeholder_portal/core/widgets/portal_widgets.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/providers/session_notifier.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class LoginScreen extends ConsumerWidget {
  const LoginScreen({super.key});

  static String? _redirectOf(BuildContext context) {
    try {
      return GoRouterState.of(context).uri.queryParameters['redirect'];
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionNotifierProvider);
    final online =
        ref.watch(onlineStatusProvider).value ??
        ref.read(connectivityServiceProvider).isOnline;
    final isMobile =
        MediaQuery.sizeOf(context).width < AppLayout.mobileBreakpoint;
    final pagePadding = ResponsiveLayout.pagePadding(context);
    final redirect = _redirectOf(context);
    final isInviteReturn = InviteRedirect.isInvitePath(redirect);
    final helperStyle = AppTextStyles.body.copyWith(
      color: AppColors.onSurfaceVariant,
    );
    final footerStyle = AppTextStyles.caption.copyWith(
      color: AppColors.onSurfaceVariant,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            if (!online)
              const OfflineBanner(
                message: "You're offline. Check your connection.",
              ),
            Expanded(
              child: Stack(
                children: [
                  if (!isMobile)
                    Container(
                      decoration: const BoxDecoration(
                        gradient: AppColors.softAccentGradient,
                      ),
                    ),
                  Center(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.all(pagePadding),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: AppLayout.loginCardMaxWidth,
                        ),
                        child: Card(
                          margin: EdgeInsets.zero,
                          color: AppColors.surfaceContainerLowest,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: const BorderSide(
                              color: AppColors.strongBorder,
                            ),
                          ),
                          elevation: 0,
                          child: Padding(
                            padding: EdgeInsets.all(isMobile ? 24 : 32),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const DevHubLogo(size: 56),
                                const SizedBox(height: 16),
                                Text(
                                  InviteRedirect.loginTitle(redirect),
                                  style: isMobile
                                      ? AppTextStyles.displayMobile
                                      : AppTextStyles.heading,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  InviteRedirect.loginHelperCopy(redirect),
                                  style: helperStyle,
                                ),
                                if (isInviteReturn) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    'After you sign in, we will return you to the invitation.',
                                    style: helperStyle,
                                  ),
                                ],
                                if (session.errorMessage != null) ...[
                                  const SizedBox(height: 16),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: AppColors.errorContainer,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.error_outline,
                                          color: AppColors.onErrorContainer,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            session.errorMessage!,
                                            style: AppTextStyles.bodyMedium
                                                .copyWith(
                                                  color: AppColors
                                                      .onErrorContainer,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 24),
                                SecondaryButton(
                                  label: session.isSigningIn
                                      ? 'Signing in...'
                                      : session.errorMessage == null
                                      ? 'Continue with Google'
                                      : 'Try again with Google',
                                  onPressed: session.isSigningIn
                                      ? null
                                      : () => ref
                                            .read(
                                              sessionNotifierProvider.notifier,
                                            )
                                            .signInWithGoogle(),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Access is read-only and limited to projects shared with you.',
                                  style: footerStyle,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
