import 'package:dev_hub_stakeholder_portal/core/constants/app_colors.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_text_styles.dart';
import 'package:dev_hub_stakeholder_portal/core/di/providers.dart';
import 'package:dev_hub_stakeholder_portal/core/router/routes.dart';
import 'package:dev_hub_stakeholder_portal/core/widgets/portal_widgets.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/providers/session_notifier.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/workspace_invite.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/invite_access.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(sessionNotifierProvider.notifier).refreshInvites();
    });
  }

  Future<void> _acceptPending(WorkspaceInvite invite) async {
    final user = ref.read(sessionNotifierProvider).authUser;
    if (user == null) return;
    final result = await ref.read(acceptInviteProvider)(
      user: user,
      workspaceId: invite.workspaceId,
      inviteId: invite.id,
    );
    if (!mounted) return;
    await result.fold(
      (failure) async {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(failure.message)));
      },
      (accepted) async {
        await ref.read(sessionNotifierProvider.notifier).refreshInvites();
        if (!mounted) return;
        context.go(AppRoutes.portalWorkspace(accepted.workspaceId));
      },
    );
  }

  Future<void> _declinePending(WorkspaceInvite invite) async {
    final user = ref.read(sessionNotifierProvider).authUser;
    if (user == null) return;
    final result = await ref.read(declineInviteProvider)(
      user: user,
      workspaceId: invite.workspaceId,
      inviteId: invite.id,
    );
    if (!mounted) return;
    await result.fold(
      (failure) async {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(failure.message)));
      },
      (_) async {
        await ref.read(sessionNotifierProvider.notifier).refreshInvites();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionNotifierProvider);
    final user = session.authUser;
    final accepted = user == null
        ? const <WorkspaceInvite>[]
        : session.invites
              .where(
                (invite) => InviteAccess.canReadProgress(
                  invite: invite,
                  signedInEmail: user.email,
                  signedInUid: user.uid,
                ),
              )
              .toList();
    final pending = session.pendingInvites;
    final padding = ResponsiveLayout.pagePadding(context);

    return Scaffold(
      backgroundColor: AppColors.surfaceContainerLow,
      appBar: AppBar(
        title: const Text('Your projects'),
        actions: [
          TextButton(
            onPressed: () async {
              await ref.read(sessionNotifierProvider.notifier).signOut();
              if (context.mounted) context.go(AppRoutes.loggedOut);
            },
            child: Text(
              'Log out',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.onSurface,
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.all(padding),
        children: [
          Text('Accepted projects', style: AppTextStyles.title),
          const SizedBox(height: 12),
          if (accepted.isEmpty)
            const Text('No accepted projects yet.', style: AppTextStyles.body)
          else
            ...accepted.map(
              (invite) => _ProjectTile(
                title: invite.workspaceName,
                subtitle: 'Open stakeholder report',
                onTap: () =>
                    context.go(AppRoutes.portalWorkspace(invite.workspaceId)),
              ),
            ),
          if (pending.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text('Pending invitations', style: AppTextStyles.title),
            const SizedBox(height: 12),
            ...pending.map(
              (invite) => _PendingTile(
                invite: invite,
                onAccept: () => _acceptPending(invite),
                onDecline: () => _declinePending(invite),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ProjectTile extends StatelessWidget {
  const _ProjectTile({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.border),
        ),
        child: ListTile(
          title: Text(
            title,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.onSurface,
            ),
          ),
          subtitle: Text(subtitle, style: AppTextStyles.caption),
          trailing: const Icon(Icons.chevron_right, color: AppColors.outline),
          onTap: onTap,
        ),
      ),
    );
  }
}

class _PendingTile extends StatelessWidget {
  const _PendingTile({
    required this.invite,
    required this.onAccept,
    required this.onDecline,
  });

  final WorkspaceInvite invite;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Pending invitation', style: AppTextStyles.caption),
          const SizedBox(height: 4),
          Text(
            invite.workspaceName,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: PrimaryButton(label: 'Accept', onPressed: onAccept),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SecondaryButton(label: 'Decline', onPressed: onDecline),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
