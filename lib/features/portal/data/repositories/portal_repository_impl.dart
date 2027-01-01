import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_copy.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/firestore_fields.dart';
import 'package:dev_hub_stakeholder_portal/core/error/failures.dart';
import 'package:dev_hub_stakeholder_portal/core/utils/portal_dates.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/announcement_sort.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/team_membership.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/data/models/announcement_model.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/data/models/member_model.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/data/models/milestone_model.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/data/models/task_model.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/data/models/team_model.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/data/models/workspace_model.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/progress_calculator.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/repositories/portal_repository.dart';
import 'package:dev_hub_stakeholder_portal/features/projects/domain/entities/project_card.dart';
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
        final avatar =
            data[FirestoreFields.workspaceAvatarUrl] as String? ??
            data[FirestoreFields.workspaceAvatarUrlLegacy] as String? ??
            '';
        summaries.add(
          WorkspaceSummary(
            id: wsDoc.id,
            name:
                data[FirestoreFields.workspaceName] as String? ??
                AppCopy.projectFallback,
            organizationName:
                data[FirestoreFields.workspaceOrganizationName] as String? ??
                '',
            avatarUrl: avatar,
            teamCount: teamsSnap.docs.length,
          ),
        );
      }
      return right(summaries);
    } catch (e) {
      return left(_mapError(e));
    }
  }

  @override
  Future<Either<Failure, List<ProjectCard>>> listProjectCards(
    List<String> workspaceIds,
  ) async {
    if (workspaceIds.isEmpty) return right(const []);

    final results = await Future.wait(
      workspaceIds.map((id) async {
        try {
          return (card: await _loadProjectCard(id), error: null as Object?);
        } catch (e) {
          return (card: null as ProjectCard?, error: e);
        }
      }),
    );

    final cards = results
        .map((result) => result.card)
        .whereType<ProjectCard>()
        .toList();
    if (cards.isEmpty) {
      final error = results.map((result) => result.error).whereType<Object>();
      if (error.isNotEmpty) {
        return left(_mapError(error.first));
      }
    }
    return right(cards);
  }

  Future<ProjectCard?> _loadProjectCard(String workspaceId) async {
    final wsRef = _firestore.collection('Workspaces').doc(workspaceId);
    final results = await Future.wait([
      wsRef.get(),
      _safeQuery(wsRef.collection('Members')),
      _safeQuery(wsRef.collection('Teams')),
    ]);
    final wsDoc = results[0] as DocumentSnapshot<Map<String, dynamic>>;
    final membersSnap = results[1] as QuerySnapshot<Map<String, dynamic>>?;
    final teamsSnap = results[2] as QuerySnapshot<Map<String, dynamic>>?;
    if (!wsDoc.exists || wsDoc.data() == null) return null;

    final data = wsDoc.data()!;
    final adminNames = _adminNames(data, membersSnap);

    var progressPercent = 0;
    var progressLabel = 'Progress unavailable';
    var overdueCount = 0;
    if (teamsSnap != null) {
      try {
        final taskSnaps = await Future.wait(
          teamsSnap.docs.map(
            (team) => _safeQuery(team.reference.collection('Tasks')),
          ),
        );
        final tasks = <TaskStatusInput>[];
        var tasksLoaded = true;
        for (final snap in taskSnaps) {
          if (snap == null) {
            tasksLoaded = false;
            break;
          }
          for (final doc in snap.docs) {
            final task = TaskModel.fromFirestore(
              id: doc.id,
              data: doc.data(),
              teamName: '',
            );
            tasks.add(
              TaskStatusInput(status: task.status, isOverdue: task.isOverdue),
            );
          }
        }
        if (tasksLoaded) {
          final progress = _calculator.calculate(tasks);
          progressPercent = progress.percent;
          progressLabel = progress.label;
          overdueCount = progress.overdueCount;
        }
      } catch (_) {
        progressLabel = 'Progress unavailable';
      }
    }

    final updatedAt =
        data[FirestoreFields.workspaceUpdatedAt] as String? ??
        data[FirestoreFields.workspaceUpdatedAtLegacy] as String?;
    return ProjectCard(
      id: wsDoc.id,
      name:
          data[FirestoreFields.workspaceName] as String? ??
          AppCopy.projectFallback,
      avatarUrl:
          data[FirestoreFields.workspaceAvatarUrl] as String? ??
          data[FirestoreFields.workspaceAvatarUrlLegacy] as String? ??
          '',
      adminNames: adminNames,
      progressPercent: progressPercent,
      progressLabel: progressLabel,
      organizationName:
          data[FirestoreFields.workspaceOrganizationName] as String? ?? '',
      updatedAtLabel: PortalDates.format(updatedAt),
      overdueCount: overdueCount,
    );
  }

  Future<QuerySnapshot<Map<String, dynamic>>?> _safeQuery(
    CollectionReference<Map<String, dynamic>> collection,
  ) async {
    try {
      return await collection.get();
    } catch (_) {
      return null;
    }
  }

  List<String> _adminNames(
    Map<String, dynamic> data,
    QuerySnapshot<Map<String, dynamic>>? membersSnap,
  ) {
    if (membersSnap == null) return const [];
    final adminIds = <String>{
      ..._stringList(data[FirestoreFields.adminUids]),
      if ((data[FirestoreFields.adminId] ?? '').toString().trim().isNotEmpty)
        data[FirestoreFields.adminId].toString(),
    };

    String displayName(Map<String, dynamic> member) {
      final name =
          (member[FirestoreFields.memberName] as String?)?.trim() ?? '';
      final login =
          (member[FirestoreFields.memberLogin] as String?)?.trim() ?? '';
      return name.isNotEmpty ? name : login;
    }

    bool matchesAdmin(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
      final memberId = (doc.data()[FirestoreFields.memberId] ?? doc.id)
          .toString();
      return adminIds.contains(doc.id) || adminIds.contains(memberId);
    }

    final matched =
        membersSnap.docs
            .where(matchesAdmin)
            .map((doc) => displayName(doc.data()))
            .where((name) => name.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    if (matched.isNotEmpty) return matched;

    return membersSnap.docs
        .where((doc) {
          final role = (doc.data()[FirestoreFields.memberRole] as String? ?? '')
              .toLowerCase();
          return role == 'workspace admin' || role == 'admin';
        })
        .map((doc) => displayName(doc.data()))
        .where((name) => name.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
  }

  List<String> _stringList(dynamic raw) {
    if (raw is! List) return const [];
    return raw.map((item) => item.toString()).toList();
  }

  @override
  Future<Either<Failure, PortalData>> loadPortal(String workspaceId) async {
    try {
      final wsRef = _firestore.collection('Workspaces').doc(workspaceId);
      final wsDoc = await wsRef.get();
      if (!wsDoc.exists || wsDoc.data() == null) {
        return left(const NotFoundFailure('Project not found'));
      }

      final workspace = WorkspaceModel.fromFirestore(
        workspaceId,
        wsDoc.data()!,
      );

      final teamsSnap = await wsRef.collection('Teams').get();
      final membersSnap = await wsRef.collection('Members').get();
      final taskSnaps = await Future.wait(
        teamsSnap.docs.map(
          (teamDoc) => teamDoc.reference.collection('Tasks').get(),
        ),
      );
      final tasks = <TaskModel>[];
      final teams = <TeamModel>[];

      for (var index = 0; index < teamsSnap.docs.length; index++) {
        final teamDoc = teamsSnap.docs[index];
        final teamData = teamDoc.data();
        final team = TeamModel.fromFirestore(teamDoc.id, teamData);
        final taskSnap = taskSnaps[index];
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
        final leadRaw =
            teamData[FirestoreFields.teamLeadIds] ??
            teamData[FirestoreFields.teamLeadIdsLegacy];
        if (leadRaw is List) {
          leadIds.addAll(leadRaw.map((e) => e.toString()));
        }

        final memberIds = <String>{};
        final memberIdList =
            teamData[FirestoreFields.teamMemberIds] ??
            teamData[FirestoreFields.teamMemberIdsLegacy];
        if (memberIdList is List) {
          memberIds.addAll(memberIdList.map((e) => e.toString()));
        }

        final members =
            membersSnap.docs
                .where(
                  (doc) => memberBelongsToTeam(
                    teamId: teamDoc.id,
                    memberDocId: doc.id,
                    memberData: doc.data(),
                    teamMemberIds: memberIds,
                  ),
                )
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
      final milestones =
          milestonesSnap.docs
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
      final announcements =
          announcementsSnap.docs
              .map((d) => AnnouncementModel.fromFirestore(d.id, d.data()))
              .toList()
            ..sort(compareAnnouncements);

      final progress = _calculator.calculate(
        tasks
            .map(
              (t) => TaskStatusInput(status: t.status, isOverdue: t.isOverdue),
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
      return left(_mapError(e));
    }
  }

  Failure _mapError(Object error) {
    if (error is FirebaseException && error.code == 'permission-denied') {
      return const UnauthorizedFailure(
        'You don\'t have access to this project.',
      );
    }
    return ServerFailure(error.toString());
  }
}
