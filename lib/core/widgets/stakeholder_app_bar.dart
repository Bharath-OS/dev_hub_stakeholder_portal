import 'package:dev_hub_stakeholder_portal/core/constants/app_colors.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_layout.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_text_styles.dart';
import 'package:dev_hub_stakeholder_portal/core/di/providers.dart';
import 'package:dev_hub_stakeholder_portal/core/router/routes.dart';
import 'package:dev_hub_stakeholder_portal/core/widgets/devhub_logo.dart';
import 'package:dev_hub_stakeholder_portal/core/widgets/portal_widgets.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/providers/session_notifier.dart';
import 'package:dev_hub_stakeholder_portal/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class StakeholderAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const StakeholderAppBar({super.key, this.onLogoTap});

  final VoidCallback? onLogoTap;

  @override
  Size get preferredSize {
    final views = WidgetsBinding.instance.platformDispatcher.views;
    final topInset = views.isEmpty || views.first.devicePixelRatio == 0
        ? 0.0
        : views.first.viewPadding.top / views.first.devicePixelRatio;
    return Size.fromHeight(AppLayout.appBarHeight + topInset);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionNotifierProvider);
    final user = session.authUser;
    final compact = MediaQuery.sizeOf(context).width < 380;

    return Material(
      color: AppColors.surfaceContainerLowest,
      child: SafeArea(
        bottom: false,
        child: Container(
          height: AppLayout.appBarHeight,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.strongBorder)),
          ),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap:
                      onLogoTap ??
                      () {
                        final current = ref.read(sessionNotifierProvider);
                        if (current.isAuthenticated &&
                            current.invitesLoaded &&
                            current.invites.isEmpty) {
                          context.go(AppRoutes.noAccess);
                          return;
                        }
                        context.go(AppRoutes.home);
                      },
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 4,
                    ),
                    child: Row(
                      children: [
                        const DevHubLogo(size: 32),
                        if (!compact) ...[
                          const SizedBox(width: 12),
                          Flexible(
                            child: Text(
                              'DevHub Stakeholder Portal',
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: AppColors.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Notifications',
                onPressed: () => _openNotifications(context, ref),
                icon: const Icon(
                  Icons.notifications_none,
                  color: AppColors.headingTextColor,
                ),
              ),
              const SizedBox(width: 4),
              PopupMenuButton<String>(
                tooltip: 'Account',
                offset: const Offset(0, 8),
                onSelected: (value) async {
                  if (value != 'logout') return;
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Log out?'),
                      content: const Text(
                        'You will need to sign in again to view your projects.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Cancel'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Log out'),
                        ),
                      ],
                    ),
                  );
                  if (confirmed != true || !context.mounted) return;
                  await ref.read(sessionNotifierProvider.notifier).signOut();
                  if (context.mounted) context.go(AppRoutes.loggedOut);
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    enabled: false,
                    child: Text(
                      user?.email ?? '',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                  const PopupMenuDivider(),
                  const PopupMenuItem(value: 'logout', child: Text('Log out')),
                ],
                child: MemberAvatar(
                  name: (user?.displayName.isNotEmpty ?? false)
                      ? user!.displayName
                      : (user?.email ?? 'Stakeholder'),
                  imageUrl: (user?.photoUrl.isNotEmpty ?? false)
                      ? user!.photoUrl
                      : null,
                  size: 36,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openNotifications(BuildContext context, WidgetRef ref) async {
    final notifications = ref.read(notificationsRepositoryProvider);
    final email = ref.read(sessionNotifierProvider).authUser?.email ?? '';
    final enabledResult = await notifications.isEnabled();
    var enabled = enabledResult.fold((_) => false, (value) => value);
    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.surfaceContainerLowest,
          title: Text('Notifications', style: AppTextStyles.title),
          content: StatefulBuilder(
            builder: (context, setState) {
              final statusText = switch (notifications.support) {
                NotificationSupport.unsupported =>
                  'This browser does not support push notifications.',
                NotificationSupport.blocked =>
                  'Notifications are blocked in this browser.',
                NotificationSupport.supported =>
                  enabled
                      ? 'You will get updates for accepted projects.'
                      : 'Turn on updates for accepted projects.',
              };
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(statusText, style: AppTextStyles.body),
                  if (notifications.support == NotificationSupport.supported)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Project updates'),
                      value: enabled,
                      onChanged: (value) async {
                        final result = await notifications.setEnabled(
                          email,
                          value,
                        );
                        if (!context.mounted) return;
                        result.fold((failure) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(failure.message)),
                          );
                        }, (_) => setState(() => enabled = value));
                      },
                    ),
                ],
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }
}
