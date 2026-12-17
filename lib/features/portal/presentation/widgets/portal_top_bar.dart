import 'package:dev_hub_stakeholder_portal/core/constants/app_colors.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_text_styles.dart';
import 'package:dev_hub_stakeholder_portal/core/di/providers.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/providers/session_notifier.dart';
import 'package:dev_hub_stakeholder_portal/core/router/routes.dart';
import 'package:dev_hub_stakeholder_portal/core/widgets/portal_widgets.dart';
import 'package:dev_hub_stakeholder_portal/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:dev_hub_stakeholder_portal/features/projects/domain/entities/workspace_summary.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class PortalTopBar extends ConsumerWidget {
  const PortalTopBar({
    super.key,
    required this.currentWorkspaceName,
    required this.workspaces,
    required this.currentWorkspaceId,
    required this.stakeholderEmail,
    required this.stakeholderName,
    required this.stakeholderPhoto,
  });

  final String currentWorkspaceName;
  final List<WorkspaceSummary> workspaces;
  final String currentWorkspaceId;
  final String stakeholderEmail;
  final String stakeholderName;
  final String stakeholderPhoto;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isMobile = MediaQuery.sizeOf(context).width < 600;
    final notifications = ref.watch(notificationsRepositoryProvider);

    return Container(
      height: isMobile ? 56 : 64,
      decoration: const BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          const MemberAvatar(name: 'DevHub', size: 32),
          const SizedBox(width: 8),
          Text('DevHub', style: AppTextStyles.title),
          if (!isMobile) ...[
            const SizedBox(width: 12),
            const Text('·', style: AppTextStyles.caption),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                currentWorkspaceName,
                style: AppTextStyles.bodyMedium.copyWith(color: AppColors.onSurface),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ] else
            const Spacer(),
          if (workspaces.length > 1)
            _ProjectSwitcher(
              workspaces: workspaces,
              currentWorkspaceId: currentWorkspaceId,
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.pillBackground,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                currentWorkspaceName,
                style: AppTextStyles.caption.copyWith(color: AppColors.onSurface),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          IconButton(
            tooltip: 'Push notifications',
            onPressed: () => _openNotificationsMenu(context, ref, notifications),
            icon: Icon(
              Icons.notifications_none,
              color: AppColors.headingTextColor,
            ),
          ),
          PopupMenuButton<String>(
            offset: const Offset(0, 8),
            icon: MemberAvatar(
              name: stakeholderName,
              imageUrl: stakeholderPhoto.isEmpty ? null : stakeholderPhoto,
              size: 32,
            ),
            onSelected: (value) async {
              if (value == 'logout') {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (context) => const _LogoutDialog(),
                );
                if (confirmed == true) {
                  await ref.read(sessionNotifierProvider.notifier).signOut();
                  if (context.mounted) context.go(AppRoutes.loggedOut);
                }
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                enabled: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stakeholderName,
                      style: AppTextStyles.bodyMedium
                          .copyWith(color: AppColors.onSurface),
                    ),
                    Text(stakeholderEmail, style: AppTextStyles.caption),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(value: 'logout', child: Text('Log out')),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _openNotificationsMenu(
    BuildContext context,
    WidgetRef ref,
    NotificationsRepository notifications,
  ) async {
    final enabledResult = await notifications.isEnabled();
    final enabled = enabledResult.fold((_) => false, (value) => value);
    if (!context.mounted) return;

    await showMenu<void>(
      context: context,
      position: const RelativeRect.fromLTRB(1000, 80, 16, 0),
      items: [
        PopupMenuItem(
          enabled: false,
          child: Text('Push notifications', style: AppTextStyles.bodyMedium),
        ),
        PopupMenuItem(
          child: StatefulBuilder(
            builder: (context, setState) {
              final statusText = switch (notifications.support) {
                NotificationSupport.unsupported => 'Not supported',
                NotificationSupport.blocked => 'Blocked in browser',
                NotificationSupport.supported =>
                  enabled ? 'Enabled' : 'Disabled',
              };
              return Row(
                children: [
                  Expanded(child: Text(statusText, style: AppTextStyles.caption)),
                  Switch(
                    value: enabled,
                    onChanged: notifications.support ==
                            NotificationSupport.supported
                        ? (value) async {
                            await notifications.setEnabled(
                              stakeholderEmail,
                              value,
                            );
                            setState(() {});
                          }
                        : null,
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ProjectSwitcher extends StatelessWidget {
  const _ProjectSwitcher({
    required this.workspaces,
    required this.currentWorkspaceId,
  });

  final List<WorkspaceSummary> workspaces;
  final String currentWorkspaceId;

  @override
  Widget build(BuildContext context) {
    final current = workspaces.firstWhere(
      (w) => w.id == currentWorkspaceId,
      orElse: () => workspaces.first,
    );

    return PopupMenuButton<String>(
      offset: const Offset(0, 8),
      onSelected: (workspaceId) => context.go(AppRoutes.portalWorkspace(workspaceId)),
      itemBuilder: (context) => workspaces
          .map(
            (workspace) => PopupMenuItem<String>(
              value: workspace.id,
              child: Container(
                color: workspace.id == currentWorkspaceId
                    ? AppColors.primaryFixed
                    : AppColors.transparent,
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    MemberAvatar(
                      name: workspace.name,
                      imageUrl: workspace.avatarUrl.isEmpty
                          ? null
                          : workspace.avatarUrl,
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        workspace.name,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: workspace.id == currentWorkspaceId
                              ? AppColors.onPrimaryFixed
                              : AppColors.onSurface,
                        ),
                      ),
                    ),
                    if (workspace.id == currentWorkspaceId)
                      const Icon(Icons.check, color: AppColors.primary),
                  ],
                ),
              ),
            ),
          )
          .toList(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.outlineVariant),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            MemberAvatar(
              name: current.name,
              imageUrl:
                  current.avatarUrl.isEmpty ? null : current.avatarUrl,
              size: 24,
            ),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 140),
              child: Text(
                current.name,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodyMedium.copyWith(color: AppColors.onSurface),
              ),
            ),
            const Icon(Icons.expand_more, color: AppColors.outline),
          ],
        ),
      ),
    );
  }
}

class _LogoutDialog extends StatelessWidget {
  const _LogoutDialog();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text('Log out?', style: AppTextStyles.title),
      content: const Text(
        "You'll need to sign in with Google again to view your projects.",
        style: AppTextStyles.body,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(
            'Cancel',
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.onSurfaceVariant),
          ),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
          child: const Text('Log out'),
        ),
      ],
    );
  }
}