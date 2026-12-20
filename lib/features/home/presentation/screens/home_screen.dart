import 'package:cached_network_image/cached_network_image.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_colors.dart';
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
  String? _cardError;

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
      _cardError = null;
    });
    final result = await ref
        .read(portalRepositoryProvider)
        .listProjectCards(ids);
    if (!mounted) return;
    result.fold(
      (failure) => setState(() {
        _loadingCards = false;
        _cardError = failure.message;
      }),
      (cards) => setState(() {
        _cards = cards;
        _loadingCards = false;
      }),
    );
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
      (_) async {
        await _refresh();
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
    final pending = session.pendingInvites;
    final padding = ResponsiveLayout.pagePadding(context);
    final width = MediaQuery.sizeOf(context).width;
    final columns = width >= 1100
        ? 3
        : width >= 720
        ? 2
        : 1;

    ref.listen(sessionNotifierProvider, (previous, next) {
      if (previous?.acceptedWorkspaceIds.join() !=
          next.acceptedWorkspaceIds.join()) {
        _loadCards();
      }
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const StakeholderAppBar(),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: EdgeInsets.fromLTRB(padding, 28, padding, 40),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Your Projects', style: AppTextStyles.heading),
                    const SizedBox(height: 8),
                    Text(
                      'Open a project to see its latest progress.',
                      style: AppTextStyles.body,
                    ),
                    const SizedBox(height: 24),
                    if (_loadingCards && _cards.isEmpty)
                      _ProjectGridSkeleton(columns: columns)
                    else if (_cardError != null)
                      StateView(
                        icon: Icons.error_outline,
                        title: 'Projects could not be loaded',
                        message: _cardError!,
                        actionLabel: 'Try again',
                        onAction: _loadCards,
                      )
                    else if (_cards.isEmpty)
                      const _EmptyProjects()
                    else
                      _ProjectGrid(
                        cards: _cards,
                        columns: columns,
                        onOpen: (card) =>
                            context.go(AppRoutes.portalWorkspace(card.id)),
                      ),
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
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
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
                  backgroundColor: AppColors.surfaceContainerHigh,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 8),
              Text(card.progressLabel, style: AppTextStyles.caption),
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
      borderRadius: BorderRadius.circular(12),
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
                radius: 12,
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
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: const Text(
        'No accepted projects yet. Accept an invitation to see it here.',
        style: AppTextStyles.body,
      ),
    );
  }
}

class _PendingInvite extends StatelessWidget {
  const _PendingInvite({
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
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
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
