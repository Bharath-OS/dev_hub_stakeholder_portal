import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub_stakeholder_portal/core/error/failures.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/data/models/announcement_model.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/data/models/member_model.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/data/models/milestone_model.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/data/models/task_model.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/data/models/team_model.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/data/models/workspace_model.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/progress_calculator.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/repositories/portal_repository.dart';
import 'package:dev_hub_stakeholder_portal/features/projects/domain/entities/workspace_summary.dart';
import 'package:fpdart/fpdart.dart';

class PortalRepositoryImpl implements PortalRepository {
  PortalRepositoryImpl(this._firestore, {ProgressCalculator? calculator})
      : _calculator = calculator ?? const ProgressCalculator();

  final FirebaseFirestore _firestore;
  final ProgressCalculator _calculator;

  @override
  Future<Either<Failure, List<WorkspaceSummary>>> listWorkspaceSummaries(
    List<String> workspaceIds,
  ) async {
    try {
      final summaries = <WorkspaceSummary>[];
      for (final id in workspaceIds) {
        final wsDoc = await _firestore.collection('Workspaces').doc(id).get();
        if (!wsDoc.exists || wsDoc.data() == null) continue;
        final data = wsDoc.data()!;
        final teamsSnap = await wsDoc.reference.collection('Teams').get();
        final avatar = data['Avatar Url'] as String? ??
            data['avatarUrl'] as String? ??
            '';
        summaries.add(
          WorkspaceSummary(
            id: wsDoc.id,
            name: data['Name'] as String? ?? 'Project',
            organizationName: data['Organization Name'] as String? ?? '',
            avatarUrl: avatar,
            teamCount: teamsSnap.docs.length,
          ),
        );
      }
      return right(summaries);
    } catch (e) {
      return left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, PortalData>> loadPortal(String workspaceId) async {
    try {
      final wsRef = _firestore.collection('Workspaces').doc(workspaceId);
      final wsDoc = await wsRef.get();
      if (!wsDoc.exists || wsDoc.data() == null) {
        return left(const NotFoundFailure('Project not found'));
      }

      final workspace =
          WorkspaceModel.fromFirestore(workspaceId, wsDoc.data()!);

      final teamsSnap = await wsRef.collection('Teams').get();
      final tasks = <TaskModel>[];
      final teams = <TeamModel>[];

      for (final teamDoc in teamsSnap.docs) {
        final teamData = teamDoc.data();
        final team = TeamModel.fromFirestore(teamDoc.id, teamData);
        final taskSnap = await teamDoc.reference.collection('Tasks').get();
        for (final taskDoc in taskSnap.docs) {
          tasks.add(
            TaskModel.fromFirestore(
              id: taskDoc.id,
              data: taskDoc.data(),
              teamName: team.name,
            ),
          );
        }

        final leadIds = <String>{};
        final leadRaw = teamData['team lead ids'] ?? teamData['team leads'];
        if (leadRaw is List) {
          leadIds.addAll(leadRaw.map((e) => e.toString()));
        }

        final membersSnap = await wsRef.collection('Members').get();
        final memberIds = <String>{};
        final memberIdList = teamData['member ids'] ?? teamData['members'];
        if (memberIdList is List) {
          memberIds.addAll(memberIdList.map((e) => e.toString()));
        }

        final members = membersSnap.docs
            .where((doc) => memberIds.isEmpty || memberIds.contains(doc.id))
            .map(
              (doc) => MemberModel.fromFirestore(
                doc.id,
                doc.data(),
                teamLeadIds: leadIds,
              ),
            )
            .toList()
          ..sort((a, b) {
            if (a.isTeamLead == b.isTeamLead) {
              return a.name.compareTo(b.name);
            }
            return a.isTeamLead ? -1 : 1;
          });

        teams.add(
          TeamModel(
            id: team.id,
            name: team.name,
            avatarUrl: team.avatarUrl,
            membersCount: members.length,
            members: members,
          ),
        );
      }

      final milestonesSnap = await wsRef.collection('Milestones').get();
      final milestones = milestonesSnap.docs
          .map((d) => MilestoneModel.fromFirestore(d.id, d.data()))
          .toList()
        ..sort((a, b) {
          if (a.state != b.state) {
            return a.state == 'open' ? -1 : 1;
          }
          final aDue = a.dueDate ?? '';
          final bDue = b.dueDate ?? '';
          return aDue.compareTo(bDue);
        });

      final announcementsSnap = await wsRef.collection('Announcements').get();
      final announcements = announcementsSnap.docs
          .map((d) => AnnouncementModel.fromFirestore(d.id, d.data()))
          .toList()
        ..sort((a, b) => b.createdAtLabel.compareTo(a.createdAtLabel));

      final progress = _calculator.calculate(
        tasks
            .map(
              (t) => TaskStatusInput(
                status: t.status,
                isOverdue: t.isOverdue,
              ),
            )
            .toList(),
      );

      return right(
        PortalSnapshot(
          workspace: workspace,
          progress: progress,
          tasks: tasks,
          milestones: milestones,
          teams: teams,
          announcements: announcements,
        ),
      );
    } catch (e) {
      return left(ServerFailure(e.toString()));
    }
  }
}