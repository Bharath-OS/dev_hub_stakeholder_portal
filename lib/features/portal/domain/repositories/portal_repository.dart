import 'package:dev_hub_stakeholder_portal/core/error/failures.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/announcement_item.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/feature_task.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/milestone_item.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/team_member.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/workspace_overview.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/progress_calculator.dart';
import 'package:dev_hub_stakeholder_portal/features/projects/domain/entities/project_card.dart';
import 'package:dev_hub_stakeholder_portal/features/projects/domain/entities/workspace_summary.dart';
import 'package:fpdart/fpdart.dart';

class PortalSnapshot extends PortalData {
  const PortalSnapshot({
    required super.workspace,
    required super.progress,
    required super.tasks,
    required super.milestones,
    required super.teams,
    required super.announcements,
  });
}

class PortalData {
  const PortalData({
    required this.workspace,
    required this.progress,
    required this.tasks,
    required this.milestones,
    required this.teams,
    required this.announcements,
  });

  final WorkspaceOverview workspace;
  final ProgressResult progress;
  final List<FeatureTask> tasks;
  final List<MilestoneItem> milestones;
  final List<ProjectTeam> teams;
  final List<AnnouncementItem> announcements;
}

abstract class PortalRepository {
  Future<Either<Failure, List<WorkspaceSummary>>> listWorkspaceSummaries(
    List<String> workspaceIds,
  );

  Future<Either<Failure, List<ProjectCard>>> listProjectCards(
    List<String> workspaceIds,
  );

  Future<Either<Failure, PortalData>> loadPortal(String workspaceId);
}
