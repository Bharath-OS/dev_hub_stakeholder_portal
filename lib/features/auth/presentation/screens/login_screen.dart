import 'package:dev_hub_stakeholder_portal/core/constants/app_colors.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_text_styles.dart';
import 'package:dev_hub_stakeholder_portal/core/di/providers.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/providers/session_notifier.dart';
import 'package:dev_hub_stakeholder_portal/core/widgets/portal_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class LoginScreen extends ConsumerWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionNotifierProvider);
    final online = ref.watch(connectivityServiceProvider).isOnline;
    final isMobile = MediaQuery.sizeOf(context).width < 600;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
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
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Card(
                      margin: EdgeInsets.all(isMobile ? 16 : 24),
                      color: AppColors.surfaceContainerLowest,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: AppColors.border),
                      ),
                      elevation: 0,
                      child: Padding(
                        padding: EdgeInsets.all(isMobile ? 24 : 32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const MemberAvatar(name: 'DevHub', size: 48),
                            const SizedBox(height: 16),
                            Text('STAKEHOLDER PORTAL', style: AppTextStyles.overline),
                            const SizedBox(height: 8),
                            Text(
                              'Welcome to DevHub',
                              style: isMobile
                                  ? AppTextStyles.displayMobile
                                  : AppTextStyles.heading,
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Sign in with the Google account your project admin added as a stakeholder.',
                              style: AppTextStyles.body,
                            ),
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
                                        style: AppTextStyles.bodyMedium.copyWith(
                                          color: AppColors.onErrorContainer,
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
                                  : 'Continue with Google',
                              onPressed: session.isSigningIn
                                  ? null
                                  : () => ref
                                      .read(sessionNotifierProvider.notifier)
                                      .signInWithGoogle(),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'Access is read-only and limited to projects shared with you.',
                              style: AppTextStyles.caption,
                            ),
                          ],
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
    );
  }
}