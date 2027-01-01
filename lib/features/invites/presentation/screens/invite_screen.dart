import 'package:dev_hub_stakeholder_portal/core/constants/app_colors.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_layout.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_radii.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_spacing.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_text_styles.dart';
import 'package:dev_hub_stakeholder_portal/core/di/providers.dart';
import 'package:dev_hub_stakeholder_portal/core/error/failures.dart';
import 'package:dev_hub_stakeholder_portal/core/router/routes.dart';
import 'package:dev_hub_stakeholder_portal/core/widgets/portal_widgets.dart';
import 'package:dev_hub_stakeholder_portal/core/widgets/stakeholder_app_bar.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/providers/session_notifier.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/invite_status.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/workspace_invite.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/invite_access.dart';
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
  Failure? _failure;
  WorkspaceInvite? _invite;
  int _loadId = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void didUpdateWidget(covariant InviteScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.workspaceId != widget.workspaceId ||
        oldWidget.inviteId != widget.inviteId ||
        oldWidget.inviteToken != widget.inviteToken) {
      _invite = null;
      _error = null;
      _failure = null;
      _declined = false;
      _loading = true;
      _load();
    }
  }

  Future<void> _load() async {
    final loadId = ++_loadId;
    final session = ref.read(sessionNotifierProvider);
    if (!session.isBootstrapped) {
      return;
    }
    final user = session.authUser;
    if (user == null) {
      setState(() {
        _loading = false;
        _error = 'Sign in to view this invitation.';
        _failure = const UnauthorizedFailure(
          'Sign in to view this invitation.',
        );
      });
      return;
    }

    final result = await ref.read(resolveInviteLinkProvider)(
      user: user,
      workspaceId: widget.workspaceId,
      inviteId: widget.inviteId,
      inviteToken: widget.inviteToken,
    );

    if (!mounted || loadId != _loadId) return;
    result.fold(
      (failure) => setState(() {
        _loading = false;
        _error = failure.message;
        _failure = failure;
      }),
      (invite) {
        if (invite.status == InviteStatus.accepted) {
          _handleAcceptedInvite(invite);
          return;
        }
        setState(() {
          _loading = false;
          _invite = invite;
          _error = null;
          _failure = null;
        });
      },
    );
  }

  void _handleAcceptedInvite(WorkspaceInvite invite) {
    final user = ref.read(sessionNotifierProvider).authUser;
    final canOpen =
        user != null &&
        InviteAccess.canReadProgress(
          invite: invite,
          signedInEmail: user.email,
          signedInUid: user.uid,
        );
    if (canOpen) {
      setState(() {
        _loading = true;
        _invite = invite;
        _error = null;
        _failure = null;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.go(AppRoutes.portalWorkspace(invite.workspaceId));
      });
      return;
    }

    setState(() {
      _loading = false;
      _invite = invite;
      _error =
          'This invitation is linked to another Google account and cannot be opened.';
      _failure = const UnauthorizedFailure(
        'This invitation is linked to another Google account and cannot be opened.',
      );
    });
  }

  Future<void> _accept() async {
    if (_acting) return;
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
          _failure = failure;
        });
      },
      (invite) async {
        await ref.read(sessionNotifierProvider.notifier).refreshInvites();
        if (!mounted) return;
        ref
            .read(sessionNotifierProvider.notifier)
            .selectWorkspace(invite.workspaceId);
        setState(() => _acting = false);
        context.go(AppRoutes.portalWorkspace(invite.workspaceId));
      },
    );
  }

  Future<void> _decline() async {
    if (_acting) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Decline this invitation?'),
        content: const Text(
          'You will not be able to open this project unless the admin sends a new invite.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Decline'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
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
          _failure = failure;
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

  bool get _shouldOfferSwitchAccount {
    if (_error != null && _error!.startsWith('Switch to ')) return true;
    if (_failure is UnauthorizedFailure) return true;
    final message = _error?.toLowerCase() ?? '';
    return message.contains('could not be loaded') ||
        message.contains('permission-denied') ||
        message.contains('insufficient permissions');
  }

  String _errorMessageForDisplay(String? signedInEmail) {
    final message = _error ?? '';
    if (!_shouldOfferSwitchAccount) return message;
    final email = signedInEmail?.trim() ?? '';
    if (email.isEmpty) return message;
    if (message.contains(email)) return message;
    return '$message\n\nSigned in as $email.';
  }

  Future<void> _switchAccount() async {
    final returnUrl = AppRoutes.inviteLink(
      workspaceId: widget.workspaceId,
      inviteId: widget.inviteId,
      inviteToken: widget.inviteToken,
    );
    await ref.read(sessionNotifierProvider.notifier).signOut();
    if (!mounted) return;
    context.go(AppRoutes.loginWithRedirect(returnUrl));
  }

  double _pagePaddingForWidth(double width) {
    if (width >= AppLayout.desktopBreakpoint) {
      return AppSpacing.desktopPagePadding;
    }
    if (width >= AppLayout.mobileBreakpoint) {
      return AppSpacing.tabletPagePadding;
    }
    return AppSpacing.mobilePagePadding;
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
      body: SafeArea(
        top: session.isAuthenticated ? false : true,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final pagePadding = _pagePaddingForWidth(constraints.maxWidth);
            final minHeight = (constraints.maxHeight - pagePadding * 2).clamp(
              0.0,
              double.infinity,
            );
            return SingleChildScrollView(
              padding: EdgeInsets.all(pagePadding),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: minHeight),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppLayout.inviteCardMaxWidth,
                    ),
                    child: _buildBody(session.authUser?.email),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildBody(String? signedInEmail) {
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
      final switchAccount = _shouldOfferSwitchAccount;
      return StateView(
        icon: Icons.error_outline,
        title: 'Invitation unavailable',
        message: _errorMessageForDisplay(signedInEmail),
        actionLabel: switchAccount ? 'Switch account' : 'Go to home',
        onAction: switchAccount
            ? _switchAccount
            : () => context.go(AppRoutes.home),
      );
    }

    final invite = _invite!;
    if (invite.status == InviteStatus.unknown) {
      return StateView(
        icon: Icons.info_outline,
        title: 'Invitation unavailable',
        message:
            'This invitation cannot be opened. Ask the project admin to send a new invite.',
        actionLabel: 'Go to home',
        onAction: () => context.go(AppRoutes.home),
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

    if (invite.status == InviteStatus.accepted) {
      return StateView(
        icon: Icons.error_outline,
        title: 'Invitation unavailable',
        message:
            'This invitation is linked to another Google account and cannot be opened.',
        actionLabel: 'Go to home',
        onAction: () => context.go(AppRoutes.home),
      );
    }

    final invitedBy = invite.invitedBy.trim();
    return Card(
      color: AppColors.surfaceContainerLowest,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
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
        ),
      ),
    );
  }
}
