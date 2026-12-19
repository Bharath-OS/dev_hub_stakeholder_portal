import 'package:dev_hub_stakeholder_portal/core/constants/app_colors.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/providers/session_notifier.dart';
import 'package:dev_hub_stakeholder_portal/core/router/routes.dart';
import 'package:dev_hub_stakeholder_portal/core/widgets/portal_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class UnauthorizedScreen extends ConsumerWidget {
  const UnauthorizedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final email = ref.watch(sessionNotifierProvider).authUser?.email ?? '';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: StateView(
        icon: Icons.lock_outline,
        title: 'No project access',
        message:
            "The Google account $email has no stakeholder invitation. Ask your project admin to invite this email, then open the link they send.",
        actionLabel: 'Sign in with another account',
        onAction: () async {
          await ref.read(sessionNotifierProvider.notifier).signOut();
          if (context.mounted) context.go(AppRoutes.login);
        },
        iconBackground: AppColors.errorContainer,
        iconColor: AppColors.onErrorContainer,
      ),
    );
  }
}