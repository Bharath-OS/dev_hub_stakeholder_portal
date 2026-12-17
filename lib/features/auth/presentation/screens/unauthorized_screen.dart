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
            "The Google account $email isn't registered as a stakeholder for any project. Ask your project admin to add this email, then try again.",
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