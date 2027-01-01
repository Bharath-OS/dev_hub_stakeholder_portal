import 'package:dev_hub_stakeholder_portal/core/constants/app_colors.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_copy.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_layout.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_radii.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_text_styles.dart';
import 'package:dev_hub_stakeholder_portal/core/di/providers.dart';
import 'package:dev_hub_stakeholder_portal/core/router/routes.dart';
import 'package:dev_hub_stakeholder_portal/core/utils/portal_dates.dart';
import 'package:dev_hub_stakeholder_portal/core/widgets/portal_widgets.dart';
import 'package:dev_hub_stakeholder_portal/core/widgets/stakeholder_app_bar.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/providers/session_notifier.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/announcement_item.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/feature_task.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/milestone_item.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/team_member.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/repositories/portal_repository.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/task_status.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/progress_calculator.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/presentation/providers/portal_notifier.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class PortalScreen extends ConsumerStatefulWidget {
  const PortalScreen({super.key, this.workspaceId});

  final String? workspaceId;

  @override
  ConsumerState<PortalScreen> createState() => _PortalScreenState();
}

class _PortalScreenState extends ConsumerState<PortalScreen> {
  TaskWorkflowStatus? _featureFilter;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  @override
  void didUpdateWidget(covariant PortalScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.workspaceId != widget.workspaceId) {
      _featureFilter = null;
      _loadPortal();
    }
  }

  Future<void> _bootstrap() async {
    final session = ref.read(sessionNotifierProvider);
    if (!session.invitesLoaded) return;
    final workspaceIds = session.acceptedWorkspaceIds;
    if (workspaceIds.isEmpty) return;

    await ref
        .read(portalNotifierProvider.notifier)
        .loadWorkspaces(workspaceIds);
    if (!mounted) return;
    _loadPortal();
  }

  void _loadPortal() {
    final session = ref.read(sessionNotifierProvider);
    final workspaceId = widget.workspaceId ?? session.selectedWorkspaceId;
    if (workspaceId == null) return;
    if (!session.hasAccepted(workspaceId)) return;
    ref.read(portalNotifierProvider.notifier).loadPortal(workspaceId);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(sessionNotifierProvider, (previous, next) {
      if (!next.invitesLoaded) return;
      final workspaceId = widget.workspaceId;
      if (workspaceId == null || !next.hasAccepted(workspaceId)) return;
      final portal = ref.read(portalNotifierProvider);
      final alreadyShowing =
          portal.data?.workspace.id == workspaceId &&
          (portal.status == PortalStatus.success ||
              portal.status == PortalStatus.loading);
      if (alreadyShowing) return;
      _loadPortal();
    });

    final portalState = ref.watch(portalNotifierProvider);
    final online =
        ref.watch(onlineStatusProvider).value ??
        ref.read(connectivityServiceProvider).isOnline;
    final padding = ResponsiveLayout.pagePadding(context);
    final isDesktop = ResponsiveLayout.isDesktop(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const StakeholderAppBar(),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            _ReportToolbar(
              workspaceName:
                  portalState.data?.workspace.name ?? AppCopy.projectFallback,
              onBack: () => context.go(AppRoutes.home),
              onRefresh: _loadPortal,
            ),
            if (!online)
              const OfflineBanner(
                message: "You're offline. Showing the last loaded data.",
              ),
            Expanded(
              child: _buildBody(
                context,
                portalState,
                padding,
                isDesktop,
                online,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    PortalViewState portalState,
    double padding,
    bool isDesktop,
    bool online,
  ) {
    if ((portalState.status == PortalStatus.loading ||
            portalState.status == PortalStatus.initial) &&
        portalState.data == null) {
      return _loadingView(padding);
    }

    if (portalState.status == PortalStatus.error && portalState.data == null) {
      if (!online) {
        return _centeredScroll(
          StateView(
            icon: Icons.wifi_off,
            title: 'No internet connection',
            message: 'Reconnect and retry to load your project.',
            actionLabel: 'Retry',
            onAction: _loadPortal,
          ),
        );
      }
      return _centeredScroll(
        StateView(
          icon: Icons.error_outline,
          title: 'Something went wrong',
          message: portalState.failureMessage ?? 'Please try again.',
          actionLabel: 'Retry',
          onAction: _loadPortal,
        ),
      );
    }

    final data = portalState.data;
    if (data == null) {
      return _centeredScroll(
        const StateView(
          icon: Icons.folder_open,
          title: 'No projects shared yet',
          message: "Your admin hasn't shared a project with you yet.",
        ),
      );
    }

    final tasks = [...data.tasks]
      ..sort((a, b) {
        final statusOrder = _statusSort(
          a.status,
        ).compareTo(_statusSort(b.status));
        if (statusOrder != 0) return statusOrder;
        return (b.updatedAt ?? '').compareTo(a.updatedAt ?? '');
      });

    final filteredTasks = _featureFilter == null
        ? tasks
        : tasks.where((t) => t.status == _featureFilter).toList();

    return RefreshIndicator(
      onRefresh: () async => _loadPortal(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(padding),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppLayout.reportContentMaxWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (portalState.failureMessage != null) ...[
                  StateView(
                    icon: Icons.error_outline,
                    title: 'Could not refresh this project',
                    message: portalState.failureMessage!,
                    actionLabel: 'Retry',
                    onAction: _loadPortal,
                  ),
                  const SizedBox(height: 16),
                ],
                _projectHeader(
                  data.workspace.name,
                  data.workspace.description,
                  data.workspace.organizationName,
                  data.workspace.updatedAt,
                  data.workspace.avatarUrl,
                ),
                const SizedBox(height: 24),
                if (isDesktop)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _progressHero(data)),
                      const SizedBox(width: 16),
                      Expanded(child: _kpiGrid(data, compact: false)),
                    ],
                  )
                else ...[
                  _progressHero(data),
                  const SizedBox(height: 16),
                  _kpiGrid(data, compact: true),
                ],
                const SizedBox(height: 24),
                SectionCard(
                  title: 'Features (${filteredTasks.length})',
                  trailing: _featureFilterChips(),
                  child: filteredTasks.isEmpty
                      ? const _SectionEmpty(
                          message: 'No features match this filter.',
                        )
                      : Column(
                          children: filteredTasks
                              .map((task) => _FeatureRow(task: task))
                              .toList(),
                        ),
                ),
                const SizedBox(height: 16),
                SectionCard(
                  title: 'Milestones (${data.milestones.length})',
                  child: data.milestones.isEmpty
                      ? const _SectionEmpty(message: 'No milestones yet')
                      : Column(
                          children: data.milestones
                              .map((m) => _MilestoneRow(m))
                              .toList(),
                        ),
                ),
                const SizedBox(height: 16),
                SectionCard(
                  title: 'The team',
                  child: data.teams.isEmpty
                      ? const _SectionEmpty(
                          message: 'No team members added yet',
                        )
                      : Column(
                          children: data.teams
                              .map((team) => _TeamBlock(team))
                              .toList(),
                        ),
                ),
                if (data.announcements.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  SectionCard(
                    title: 'Latest updates',
                    child: Column(
                      children: data.announcements
                          .map((item) => _AnnouncementRow(item: item))
                          .toList(),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                const Center(
                  child: Text(
                    'Read-only stakeholder view · DevHub',
                    style: AppTextStyles.caption,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  int _statusSort(TaskWorkflowStatus status) {
    return switch (status) {
      TaskWorkflowStatus.inReview => 0,
      TaskWorkflowStatus.inProgress => 1,
      TaskWorkflowStatus.todo => 2,
      TaskWorkflowStatus.done => 3,
    };
  }

  Widget _featureFilterChips() {
    return Wrap(
      spacing: 8,
      children: [
        _FilterChip(
          label: 'All',
          selected: _featureFilter == null,
          onTap: () => setState(() => _featureFilter = null),
        ),
        _FilterChip(
          label: 'To Do',
          selected: _featureFilter == TaskWorkflowStatus.todo,
          onTap: () => setState(() => _featureFilter = TaskWorkflowStatus.todo),
        ),
        _FilterChip(
          label: 'In Progress',
          selected: _featureFilter == TaskWorkflowStatus.inProgress,
          onTap: () =>
              setState(() => _featureFilter = TaskWorkflowStatus.inProgress),
        ),
        _FilterChip(
          label: 'In Review',
          selected: _featureFilter == TaskWorkflowStatus.inReview,
          onTap: () =>
              setState(() => _featureFilter = TaskWorkflowStatus.inReview),
        ),
        _FilterChip(
          label: 'Done',
          selected: _featureFilter == TaskWorkflowStatus.done,
          onTap: () => setState(() => _featureFilter = TaskWorkflowStatus.done),
        ),
      ],
    );
  }

  Widget _loadingView(double padding) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(padding),
      child: const Column(
        children: [
          SkeletonBox(height: 64, width: double.infinity),
          SizedBox(height: 16),
          SkeletonBox(height: 160, width: double.infinity, radius: AppRadii.lg),
          SizedBox(height: 16),
          SkeletonBox(height: 120, width: double.infinity, radius: AppRadii.md),
        ],
      ),
    );
  }
}

Widget _centeredScroll(Widget child) {
  return LayoutBuilder(
    builder: (context, constraints) {
      return SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: child,
        ),
      );
    },
  );
}

class _ReportToolbar extends StatelessWidget {
  const _ReportToolbar({
    required this.workspaceName,
    required this.onBack,
    required this.onRefresh,
  });

  final String workspaceName;
  final VoidCallback onBack;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final padding = ResponsiveLayout.pagePadding(context);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: padding, vertical: 10),
      decoration: const BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        border: Border(bottom: BorderSide(color: AppColors.strongBorder)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showBackLabel = constraints.maxWidth >= 300;
          return Row(
            children: [
              if (showBackLabel)
                TextButton.icon(
                  onPressed: onBack,
                  icon: const Icon(Icons.arrow_back, size: 18),
                  label: const Text('Your Projects'),
                )
              else
                IconButton(
                  tooltip: 'Your Projects',
                  onPressed: onBack,
                  icon: const Icon(Icons.arrow_back),
                ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  workspaceName,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Refresh',
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh),
              ),
            ],
          );
        },
      ),
    );
  }
}

String _lastUpdatedLabel(String? updatedAt, String org) {
  final formatted = PortalDates.format(updatedAt);
  final updated = formatted.isEmpty ? '—' : formatted;
  if (org.trim().isEmpty) return 'Last updated $updated';
  return 'Last updated $updated · $org';
}

Widget _projectHeader(
  String name,
  String description,
  String org,
  String? updatedAt,
  String avatarUrl,
) {
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      MemberAvatar(
        name: name,
        imageUrl: avatarUrl.isEmpty ? null : avatarUrl,
        size: 56,
      ),
      const SizedBox(width: 16),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: AppTextStyles.displayMobile),
            if (description.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.body,
              ),
            ],
            const SizedBox(height: 4),
            Text(
              _lastUpdatedLabel(updatedAt, org),
              style: AppTextStyles.caption,
            ),
          ],
        ),
      ),
    ],
  );
}

Widget _progressHero(PortalData data) {
  final progress = data.progress;
  return Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      gradient: AppColors.overviewGradient,
      borderRadius: BorderRadius.circular(AppRadii.lg),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${progress.percent}%',
          style: AppTextStyles.display.copyWith(color: AppColors.onPrimary),
        ),
        Text(
          progress.label,
          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.onPrimary),
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.pill),
          child: LinearProgressIndicator(
            minHeight: 8,
            value: progress.total == 0 ? 0 : progress.percent / 100,
            backgroundColor: AppColors.primaryFixed,
            color: AppColors.onPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          ProgressCalculator.inReviewCreditLabel,
          style: AppTextStyles.caption.copyWith(color: AppColors.onPrimary),
        ),
      ],
    ),
  );
}

Widget _kpiGrid(PortalData data, {required bool compact}) {
  final progress = data.progress;
  final tiles = [
    _KpiTile('To Do', progress.todoCount, TaskWorkflowStatus.todo),
    _KpiTile(
      'In Progress',
      progress.inProgressCount,
      TaskWorkflowStatus.inProgress,
    ),
    _KpiTile('In Review', progress.inReviewCount, TaskWorkflowStatus.inReview),
    _KpiTile('Done', progress.doneCount, TaskWorkflowStatus.done),
  ];

  final children = [
    ...tiles.map((tile) => Expanded(child: tile)),
    if (progress.overdueCount > 0)
      Expanded(
        child: _KpiTile(
          'Overdue',
          progress.overdueCount,
          null,
          isOverdue: true,
        ),
      ),
  ];

  if (compact) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += 2) {
      final slice = children.skip(i).take(2).toList();
      rows.add(
        Row(
          children: [
            ...slice,
            if (slice.length == 1) const Expanded(child: SizedBox.shrink()),
          ],
        ),
      );
      if (i + 2 < children.length) {
        rows.add(const SizedBox(height: 8));
      }
    }
    return Column(children: rows);
  }

  return Column(children: [Row(children: children)]);
}

class _KpiTile extends StatelessWidget {
  const _KpiTile(this.label, this.count, this.status, {this.isOverdue = false});

  final String label;
  final int count;
  final TaskWorkflowStatus? status;
  final bool isOverdue;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isOverdue
            ? AppColors.errorContainer
            : AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.strongBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (status != null)
            Align(
              alignment: Alignment.centerLeft,
              child: StatusChip(status: status!),
            ),
          Text(
            '$count',
            style: AppTextStyles.heading.copyWith(
              color: isOverdue
                  ? AppColors.onErrorContainer
                  : AppColors.onSurface,
            ),
          ),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.caption.copyWith(
              color: isOverdue
                  ? AppColors.onErrorContainer
                  : AppColors.captionText,
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({required this.task});
  final FeatureTask task;

  @override
  Widget build(BuildContext context) {
    final updated = PortalDates.format(task.updatedAt);
    final due = PortalDates.format(task.dueDate);

    final dueLabel = due.isEmpty
        ? ''
        : task.isOverdue
        ? 'Overdue · Due $due'
        : 'Due $due';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            task.title,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.onSurface,
            ),
          ),
          Text(task.teamName, style: AppTextStyles.caption),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              StatusChip(status: task.status),
              PriorityChip(priority: task.priority),
              if (task.linkedPr != null) PrBadge(linkedPr: task.linkedPr!),
            ],
          ),
          if (dueLabel.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              dueLabel,
              style: AppTextStyles.caption.copyWith(
                color: task.isOverdue ? AppColors.error : AppColors.captionText,
              ),
            ),
          ],
          if (updated.isNotEmpty)
            Text('Updated $updated', style: AppTextStyles.caption),
        ],
      ),
    );
  }
}

class _MilestoneStatusChip extends StatelessWidget {
  const _MilestoneStatusChip({required this.state});

  final String state;

  @override
  Widget build(BuildContext context) {
    final closed = state == 'closed';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: closed ? AppColors.successContainer : AppColors.infoContainer,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Text(
        closed ? 'Closed' : 'Open',
        style: AppTextStyles.caption.copyWith(
          color: closed
              ? AppColors.onSuccessContainer
              : AppColors.onInfoContainer,
        ),
      ),
    );
  }
}

class _MilestoneRow extends StatelessWidget {
  const _MilestoneRow(this.milestone);
  final MilestoneItem milestone;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  milestone.title,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              _MilestoneStatusChip(state: milestone.state),
            ],
          ),
          Text(
            PortalDates.format(milestone.dueDate).isEmpty
                ? 'No due date'
                : milestone.isOverdue
                ? 'Overdue · Due ${PortalDates.format(milestone.dueDate)}'
                : 'Due ${PortalDates.format(milestone.dueDate)}',
            style: AppTextStyles.caption.copyWith(
              color: milestone.isOverdue
                  ? AppColors.error
                  : AppColors.captionText,
            ),
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: milestone.totalIssues == 0
                ? 0
                : milestone.progressPercent / 100,
            backgroundColor: AppColors.progressTrack,
            color: AppColors.primary,
          ),
          Text(
            '${milestone.closedIssueCount} of ${milestone.totalIssues} issues closed',
            style: AppTextStyles.caption,
          ),
        ],
      ),
    );
  }
}

class _TeamBlock extends StatelessWidget {
  const _TeamBlock(this.team);
  final ProjectTeam team;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${team.name} · ${team.membersCount} members',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          ...team.members.map((member) => _memberRow(member)),
        ],
      ),
    );
  }

  Widget _memberRow(TeamMember member) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.strongBorder),
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Row(
        children: [
          MemberAvatar(
            name: member.name,
            imageUrl: member.avatarUrl.isEmpty ? null : member.avatarUrl,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.onSurface,
                  ),
                ),
                Text(
                  member.login,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption,
                ),
                Text(
                  member.role,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(
                    color: member.isTeamLead
                        ? AppColors.onPrimaryFixed
                        : AppColors.onSecondaryContainer,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AnnouncementRow extends StatefulWidget {
  const _AnnouncementRow({required this.item});
  final AnnouncementItem item;

  @override
  State<_AnnouncementRow> createState() => _AnnouncementRowState();
}

class _AnnouncementRowState extends State<_AnnouncementRow> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final canExpand = item.body.trim().length > 140;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.title,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.onSurface,
            ),
          ),
          Text(
            item.body,
            maxLines: _expanded ? null : 3,
            overflow: _expanded ? TextOverflow.visible : TextOverflow.ellipsis,
          ),
          if (canExpand)
            TextButton(
              onPressed: () => setState(() => _expanded = !_expanded),
              child: Text(_expanded ? 'Show less' : 'Show more'),
            ),
          Text(
            '${item.createdByName} · ${item.createdAtLabel}',
            style: AppTextStyles.caption,
          ),
        ],
      ),
    );
  }
}

class _SectionEmpty extends StatelessWidget {
  const _SectionEmpty({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          const Icon(Icons.inbox_outlined, color: AppColors.outline),
          const SizedBox(width: 8),
          Expanded(child: Text(message, style: AppTextStyles.body)),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.pill),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primaryFixed
                : AppColors.surfaceContainer,
            borderRadius: BorderRadius.circular(AppRadii.pill),
            border: Border.all(color: AppColors.strongBorder),
          ),
          child: Text(
            label,
            style: AppTextStyles.caption.copyWith(
              color: selected
                  ? AppColors.onPrimaryFixed
                  : AppColors.captionText,
            ),
          ),
        ),
      ),
    );
  }
}
