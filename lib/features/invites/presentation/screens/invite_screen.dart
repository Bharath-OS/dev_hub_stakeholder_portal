import 'package:dev_hub_stakeholder_portal/core/constants/app_colors.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_text_styles.dart';
import 'package:dev_hub_stakeholder_portal/core/di/providers.dart';
import 'package:dev_hub_stakeholder_portal/core/router/routes.dart';
import 'package:dev_hub_stakeholder_portal/core/widgets/portal_widgets.dart';
import 'package:dev_hub_stakeholder_portal/core/widgets/stakeholder_app_bar.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/providers/session_notifier.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/invite_status.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/workspace_invite.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class InviteScreen extends ConsumerStatefulWidget {
  const InviteScreen({
    super.key,
    required this.workspaceId,
    required this.inviteId,
    required this.inviteToken,
  });

  final String workspaceId;
  final String inviteId;
  final String inviteToken;

  @override
  ConsumerState<InviteScreen> createState() => _InviteScreenState();
}

class _InviteScreenState extends ConsumerState<InviteScreen> {
  bool _loading = true;
  bool _acting = false;
  bool _declined = false;
  String? _error;
  WorkspaceInvite? _invite;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final session = ref.read(sessionNotifierProvider);
    if (!session.isBootstrapped) {
      return;
    }
    final user = session.authUser;
    if (user == null) {
      setState(() {
        _loading = false;
        _error = 'Sign in to view this invitation.';
      });
      return;
    }

    final result = await ref.read(resolveInviteLinkProvider)(
      user: user,
      workspaceId: widget.workspaceId,
      inviteId: widget.inviteId,
      inviteToken: widget.inviteToken,
    );

    if (!mounted) return;
    result.fold(
      (failure) => setState(() {
        _loading = false;
        _error = failure.message;
      }),
      (invite) => setState(() {
        _loading = false;
        _invite = invite;
      }),
    );
  }

  Future<void> _accept() async {
    final user = ref.read(sessionNotifierProvider).authUser;
    if (user == null) return;
    setState(() => _acting = true);
    final result = await ref.read(acceptInviteProvider)(
      user: user,
      workspaceId: widget.workspaceId,
      inviteId: widget.inviteId,
      inviteToken: widget.inviteToken,
    );
    if (!mounted) return;
    await result.fold(
      (failure) async {
        setState(() {
          _acting = false;
          _error = failure.message;
        });
      },
      (invite) async {
        await ref.read(sessionNotifierProvider.notifier).refreshInvites();
        ref
            .read(sessionNotifierProvider.notifier)
            .selectWorkspace(invite.workspaceId);
        if (!mounted) return;
        context.go(AppRoutes.portalWorkspace(invite.workspaceId));
      },
    );
  }

  Future<void> _decline() async {
    final user = ref.read(sessionNotifierProvider).authUser;
    if (user == null) return;
    setState(() => _acting = true);
    final result = await ref.read(declineInviteProvider)(
      user: user,
      workspaceId: widget.workspaceId,
      inviteId: widget.inviteId,
      inviteToken: widget.inviteToken,
    );
    if (!mounted) return;
    await result.fold(
      (failure) async {
        setState(() {
          _acting = false;
          _error = failure.message;
        });
      },
      (_) async {
        await ref.read(sessionNotifierProvider.notifier).refreshInvites();
        if (!mounted) return;
        setState(() {
          _acting = false;
          _declined = true;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(sessionNotifierProvider, (previous, next) {
      if (_invite == null && _error == null && next.isBootstrapped) {
        _load();
      }
    });

    final session = ref.watch(sessionNotifierProvider);
    if (!session.isBootstrapped && _loading) {
      // Wait until auth bootstrap finishes before deciding the invite is unavailable.
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: session.isAuthenticated ? const StakeholderAppBar() : null,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: _buildBody(),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading || _acting) {
      return const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SkeletonBox(height: 28, width: 240),
          SizedBox(height: 16),
          SkeletonBox(height: 48, width: double.infinity),
        ],
      );
    }

    if (_declined) {
      return StateView(
        icon: Icons.check_circle_outline,
        title: 'Invitation declined',
        message:
            'You declined this project invitation. You can still open projects you have already accepted.',
        actionLabel: 'Go to home',
        onAction: () => context.go(AppRoutes.home),
        iconBackground: AppColors.successContainer,
        iconColor: AppColors.onSuccessContainer,
      );
    }

    if (_error != null) {
      final switchAccount = _error!.startsWith('Switch to ');
      return StateView(
        icon: Icons.error_outline,
        title: 'Invitation unavailable',
        message: _error!,
        actionLabel: switchAccount ? 'Switch account' : 'Go to home',
        onAction: switchAccount
            ? () async {
                final returnUrl = AppRoutes.inviteLink(
                  workspaceId: widget.workspaceId,
                  inviteId: widget.inviteId,
                  inviteToken: widget.inviteToken,
                );
                await ref.read(sessionNotifierProvider.notifier).signOut();
                if (!mounted) return;
                context.go(AppRoutes.loginWithRedirect(returnUrl));
              }
            : () => context.go(AppRoutes.home),
      );
    }

    final invite = _invite!;
    if (invite.status == InviteStatus.accepted) {
      return StateView(
        icon: Icons.check_circle_outline,
        title: 'Already accepted',
        message: 'You already have access to ${invite.workspaceName}.',
        actionLabel: 'Open project',
        onAction: () =>
            context.go(AppRoutes.portalWorkspace(invite.workspaceId)),
        iconBackground: AppColors.successContainer,
        iconColor: AppColors.onSuccessContainer,
      );
    }

    if (invite.status == InviteStatus.rejected) {
      return StateView(
        icon: Icons.info_outline,
        title: 'Invitation declined',
        message:
            'This invitation was declined. Ask the project admin to send a new invite if you still need access.',
        actionLabel: 'Go to home',
        onAction: () => context.go(AppRoutes.home),
        iconBackground: AppColors.warningContainer,
        iconColor: AppColors.onWarningContainer,
      );
    }

    final invitedBy = invite.invitedBy.trim();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          "You're invited to ${invite.workspaceName}",
          style: AppTextStyles.heading,
          textAlign: TextAlign.center,
        ),
        if (invitedBy.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            'Invited by $invitedBy',
            style: AppTextStyles.body.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: 12),
        const Text(
          'Accept to view this project’s progress report. Decline if you do not want access.',
          style: AppTextStyles.body,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        PrimaryButton(label: 'Accept', onPressed: _accept),
        const SizedBox(height: 12),
        SecondaryButton(label: 'Decline', onPressed: _decline),
      ],
    );
  }
}
