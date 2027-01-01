import 'package:cached_network_image/cached_network_image.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_colors.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_layout.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_radii.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_text_styles.dart';
import 'package:dev_hub_stakeholder_portal/core/di/providers.dart';
import 'package:dev_hub_stakeholder_portal/core/router/routes.dart';
import 'package:dev_hub_stakeholder_portal/core/widgets/portal_widgets.dart';
import 'package:dev_hub_stakeholder_portal/core/widgets/stakeholder_app_bar.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/providers/session_notifier.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/workspace_invite.dart';
import 'package:dev_hub_stakeholder_portal/features/projects/domain/entities/project_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  List<ProjectCard> _cards = const [];
  bool _loadingCards = false;
  bool _responding = false;
  String? _cardError;
  int _cardLoadId = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  Future<void> _refresh() async {
    await ref.read(sessionNotifierProvider.notifier).refreshInvites();
    if (!mounted) return;
    await _loadCards();
  }

  Future<void> _loadCards() async {
    final loadId = ++_cardLoadId;
    final ids = ref.read(sessionNotifierProvider).acceptedWorkspaceIds;
    if (ids.isEmpty) {
      setState(() {
        _cards = const [];
        _loadingCards = false;
        _cardError = null;
      });
      return;
    }

    setState(() {
      _loadingCards = true;
      if (_cards.isEmpty) _cardError = null;
    });
    final result = await ref
        .read(portalRepositoryProvider)
        .listProjectCards(ids);
    if (!mounted || loadId != _cardLoadId) return;
    result.fold(
      (failure) => setState(() {
        _loadingCards = false;
        _cardError = failure.message;
      }),
      (cards) => setState(() {
        _cards = cards;
        _loadingCards = false;
        _cardError = null;
      }),
    );
  }

  Future<void> _acceptPending(WorkspaceInvite invite) async {
    if (_responding) return;
    final user = ref.read(sessionNotifierProvider).authUser;
    if (user == null) return;
    setState(() => _responding = true);
    final result = await ref.read(acceptInviteProvider)(
      user: user,
      workspaceId: invite.workspaceId,
      inviteId: invite.id,
    );
    if (!mounted) return;
    await result.fold(
      (failure) async {
        setState(() => _responding = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(failure.message)));
      },
      (_) async {
        await _refresh();
        if (mounted) setState(() => _responding = false);
      },
    );
  }

  Future<void> _declinePending(WorkspaceInvite invite) async {
    if (_responding) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Decline this invitation?'),
        content: Text(
          'Decline the invitation to ${invite.workspaceName}? You will need a new invite to open this project.',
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
    setState(() => _responding = true);
    final result = await ref.read(declineInviteProvider)(
      user: user,
      workspaceId: invite.workspaceId,
      inviteId: invite.id,
    );
    if (!mounted) return;
    await result.fold(
      (failure) async {
        setState(() => _responding = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(failure.message)));
      },
      (_) async {
        await ref.read(sessionNotifierProvider.notifier).refreshInvites();
        if (mounted) setState(() => _responding = false);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionNotifierProvider);
    final pending = session.pendingInvites;
    final padding = ResponsiveLayout.pagePadding(context);
    final width = MediaQuery.sizeOf(context).width;
    final columns = width >= AppLayout.homeThreeColumnBreakpoint
        ? 3
        : width >= AppLayout.homeTwoColumnBreakpoint
        ? 2
        : 1;

    ref.listen(sessionNotifierProvider, (previous, next) {
      final previousIds = [...?previous?.acceptedWorkspaceIds]..sort();
      final nextIds = [...next.acceptedWorkspaceIds]..sort();
      if (previousIds.join(',') != nextIds.join(',')) {
        _loadCards();
      }
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const StakeholderAppBar(),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: EdgeInsets.fromLTRB(padding, 28, padding, 40),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppLayout.homeContentMaxWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Your Projects', style: AppTextStyles.heading),
                      const SizedBox(height: 8),
                      Text(
                        'Open a project to see its latest progress.',
                        style: AppTextStyles.body,
                      ),
                      if (session.errorMessage != null) ...[
                        const SizedBox(height: 12),
                        StateView(
                          icon: Icons.error_outline,
                          title: 'Could not load invitations',
                          message: _safeErrorMessage(session.errorMessage!),
                          actionLabel: 'Try again',
                          onAction: _refresh,
                        ),
                      ],
                      const SizedBox(height: 24),
                      if (_loadingCards && _cards.isEmpty)
                        _ProjectGridSkeleton(columns: columns)
                      else if (_cardError != null && _cards.isEmpty)
                        StateView(
                          icon: Icons.error_outline,
                          title: 'Projects could not be loaded',
                          message: _safeErrorMessage(_cardError!),
                          actionLabel: 'Try again',
                          onAction: _loadCards,
                        )
                      else if (_cards.isEmpty)
                        const _EmptyProjects()
                      else ...[
                        if (_cardError != null) ...[
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _safeErrorMessage(_cardError!),
                                  style: AppTextStyles.body.copyWith(
                                    color: AppColors.error,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: _loadCards,
                                child: const Text('Try again'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                        ],
                        _ProjectGrid(
                          cards: _cards,
                          columns: columns,
                          onOpen: (card) =>
                              context.go(AppRoutes.portalWorkspace(card.id)),
                        ),
                      ],
                      if (pending.isNotEmpty) ...[
                        const SizedBox(height: 36),
                        Text('Invitations', style: AppTextStyles.title),
                        const SizedBox(height: 8),
                        Text(
                          'Accept an invitation to add that project here.',
                          style: AppTextStyles.body,
                        ),
                        const SizedBox(height: 16),
                        ...pending.map(
                          (invite) => _PendingInvite(
                            invite: invite,
                            busy: _responding,
                            onAccept: () => _acceptPending(invite),
                            onDecline: () => _declinePending(invite),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProjectGrid extends StatelessWidget {
  const _ProjectGrid({
    required this.cards,
    required this.columns,
    required this.onOpen,
  });

  final List<ProjectCard> cards;
  final int columns;
  final ValueChanged<ProjectCard> onOpen;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final gap = 16.0;
        final cardWidth =
            (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: cards
              .map(
                (card) => SizedBox(
                  width: cardWidth,
                  child: _ProjectCardTile(
                    card: card,
                    onTap: () => onOpen(card),
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }
}

class _ProjectCardTile extends StatelessWidget {
  const _ProjectCardTile({required this.card, required this.onTap});

  final ProjectCard card;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        side: const BorderSide(color: AppColors.strongBorder),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.md),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _WorkspaceAvatar(name: card.name, imageUrl: card.avatarUrl),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      card.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.title,
                    ),
                  ),
                ],
              ),
              if (card.organizationName.isNotEmpty ||
                  card.updatedAtLabel.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  [
                    if (card.organizationName.isNotEmpty) card.organizationName,
                    if (card.updatedAtLabel.isNotEmpty)
                      'Updated ${card.updatedAtLabel}',
                  ].join(' · '),
                  style: AppTextStyles.caption,
                ),
              ],
              const SizedBox(height: 16),
              Text(
                card.adminNames.length == 1
                    ? 'Workspace admin'
                    : 'Workspace admins',
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: 2),
              Text(
                card.adminLabel,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text('Progress', style: AppTextStyles.caption),
                  ),
                  Text(
                    '${card.progressPercent}%',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.onSurface,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  minHeight: 8,
                  value: card.progressPercent / 100,
                  backgroundColor: AppColors.progressTrack,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 8),
              Text(card.progressLabel, style: AppTextStyles.caption),
              if (card.overdueCount > 0) ...[
                const SizedBox(height: 4),
                Text(
                  card.overdueCount == 1
                      ? '1 overdue'
                      : '${card.overdueCount} overdue',
                  style: AppTextStyles.caption.copyWith(color: AppColors.error),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _WorkspaceAvatar extends StatelessWidget {
  const _WorkspaceAvatar({required this.name, required this.imageUrl});

  final String name;
  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) {
      return MemberAvatar(name: name, size: 52);
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.md),
      child: CachedNetworkImage(
        imageUrl: imageUrl,
        width: 52,
        height: 52,
        fit: BoxFit.cover,
        errorWidget: (_, _, _) => MemberAvatar(name: name, size: 52),
      ),
    );
  }
}

class _ProjectGridSkeleton extends StatelessWidget {
  const _ProjectGridSkeleton({required this.columns});

  final int columns;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 16.0;
        final cardWidth =
            (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: List.generate(
            columns,
            (_) => SizedBox(
              width: cardWidth,
              child: const SkeletonBox(
                height: 188,
                width: double.infinity,
                radius: AppRadii.md,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _EmptyProjects extends StatelessWidget {
  const _EmptyProjects();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.strongBorder),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.folder_open_outlined,
            size: 40,
            color: AppColors.captionText,
          ),
          const SizedBox(height: 12),
          Text(
            'No projects yet',
            style: AppTextStyles.title,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          const Text(
            'No accepted projects yet. Accept an invitation to see it here.',
            style: AppTextStyles.body,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _PendingInvite extends StatelessWidget {
  const _PendingInvite({
    required this.invite,
    required this.busy,
    required this.onAccept,
    required this.onDecline,
  });

  final WorkspaceInvite invite;
  final bool busy;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.strongBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(invite.workspaceName, style: AppTextStyles.title),
          const SizedBox(height: 4),
          Text(
            'Invited by ${invite.invitedBy.isEmpty ? 'the project admin' : invite.invitedBy}',
            style: AppTextStyles.caption,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: PrimaryButton(
                  label: 'Accept',
                  onPressed: busy ? null : onAccept,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SecondaryButton(
                  label: 'Decline',
                  onPressed: busy ? null : onDecline,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String _safeErrorMessage(String raw) {
  if (raw.contains('Exception:') || raw.contains('Instance of')) {
    return 'Please try again.';
  }
  return raw;
}
