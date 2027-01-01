import 'package:dev_hub_stakeholder_portal/core/constants/app_colors.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_layout.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_text_styles.dart';
import 'package:dev_hub_stakeholder_portal/core/router/routes.dart';
import 'package:dev_hub_stakeholder_portal/core/widgets/portal_widgets.dart';
import 'package:dev_hub_stakeholder_portal/core/widgets/stakeholder_app_bar.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/providers/session_notifier.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class UnauthorizedScreen extends ConsumerWidget {
  const UnauthorizedScreen({super.key});

  static const emptyAccessTitle = "You don't have access to any workspaces";
  static const emptyAccessMessage =
      'Ask a workspace admin to invite you as a stakeholder';

  Future<void> _switchAccount(BuildContext context, WidgetRef ref) async {
    await ref.read(sessionNotifierProvider.notifier).signOut();
    if (context.mounted) context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionNotifierProvider);
    final email = session.authUser?.email ?? '';
    final loadError = session.errorMessage;
    final hasLoadError = loadError != null && loadError.isNotEmpty;
    final padding = ResponsiveLayout.pagePadding(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const StakeholderAppBar(),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppLayout.inviteCardMaxWidth,
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(padding),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 72,
                            height: 72,
                            decoration: const BoxDecoration(
                              color: AppColors.errorContainer,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.lock_outline,
                              color: AppColors.onErrorContainer,
                              size: 32,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            hasLoadError
                                ? 'Could not load invitations'
                                : emptyAccessTitle,
                            style: AppTextStyles.heading,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            hasLoadError ? loadError : emptyAccessMessage,
                            style: AppTextStyles.body,
                            textAlign: TextAlign.center,
                          ),
                          if (email.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Text(
                              email,
                              style: AppTextStyles.bodyMedium,
                              textAlign: TextAlign.center,
                            ),
                          ],
                          const SizedBox(height: 24),
                          if (hasLoadError) ...[
                            PrimaryButton(
                              label: 'Retry',
                              onPressed: () {
                                ref
                                    .read(sessionNotifierProvider.notifier)
                                    .refreshInvites();
                              },
                            ),
                            const SizedBox(height: 12),
                          ],
                          if (hasLoadError)
                            SecondaryButton(
                              label: 'Sign in with another account',
                              onPressed: () => _switchAccount(context, ref),
                            )
                          else
                            PrimaryButton(
                              label: 'Sign in with another account',
                              onPressed: () => _switchAccount(context, ref),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
