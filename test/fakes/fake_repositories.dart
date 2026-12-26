import 'dart:async';

import 'package:dev_hub_stakeholder_portal/core/error/failures.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/data/models/stakeholder_model.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/entities/auth_user.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/entities/stakeholder.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/repositories/auth_repository.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/announcement_item.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/feature_task.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/milestone_item.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/task_status.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/team_member.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/workspace_overview.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/progress_calculator.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/repositories/portal_repository.dart';
import 'package:dev_hub_stakeholder_portal/features/projects/domain/entities/project_card.dart';
import 'package:dev_hub_stakeholder_portal/features/projects/domain/entities/workspace_summary.dart';
import 'package:fpdart/fpdart.dart';

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.stakeholder, this.user, this.signInFailure});

  Stakeholder? stakeholder;
  AuthUser? user;
  Failure? signInFailure;
  final _controller = StreamController<AuthUser?>.broadcast();

  @override
  Stream<AuthUser?> authStateChanges() async* {
    yield user;
    yield* _controller.stream;
  }

  @override
  AuthUser? get currentUser => user;

  void emit(AuthUser? next) {
    user = next;
    _controller.add(next);
  }

  @override
  Future<Either<Failure, AuthUser>> signInWithGoogle() async {
    if (signInFailure != null) {
      return left(signInFailure!);
    }
    final signedIn =
        user ??
        const AuthUser(
          uid: 'uid-1',
          email: 'client@example.com',
          displayName: 'Client',
          photoUrl: '',
          emailVerified: true,
        );
    user = signedIn;
    _controller.add(signedIn);
    return right(signedIn);
  }

  @override
  Future<Either<Failure, void>> signOut() async {
    user = null;
    _controller.add(null);
    return right(null);
  }

  @override
  Future<Either<Failure, Stakeholder>> verifyAndSyncStakeholder(
    AuthUser user,
  ) async {
    if (stakeholder == null) {
      return left(const UnauthorizedFailure('not registered'));
    }
    return right(stakeholder!);
  }
}

class FakePortalRepository implements PortalRepository {
  FakePortalRepository({
    this.portalData,
    this.summaries = const [],
    this.cards = const [],
    this.failure,
  });

  final PortalData? portalData;
  final List<WorkspaceSummary> summaries;
  final List<ProjectCard> cards;
  final Failure? failure;

  @override
  Future<Either<Failure, PortalData>> loadPortal(String workspaceId) async {
    if (failure != null) return left(failure!);
    if (portalData == null) {
      return left(const NotFoundFailure());
    }
    return right(portalData!);
  }

  @override
  Future<Either<Failure, List<WorkspaceSummary>>> listWorkspaceSummaries(
    List<String> workspaceIds,
  ) async {
    if (failure != null) return left(failure!);
    return right(summaries);
  }

  @override
  Future<Either<Failure, List<ProjectCard>>> listProjectCards(
    List<String> workspaceIds,
  ) async {
    if (failure != null) return left(failure!);
    if (cards.isNotEmpty) return right(cards);
    return right(
      workspaceIds
          .map(
            (id) => ProjectCard(
              id: id,
              name: id == 'ws-1' ? 'Acme Portal' : id,
              avatarUrl: '',
              adminNames: const ['Workspace Admin'],
              progressPercent: 40,
              progressLabel: '2 of 5 tasks done',
            ),
          )
          .toList(),
    );
  }
}

PortalData samplePortalData() {
  const workspace = WorkspaceOverview(
    id: 'ws-1',
    name: 'Acme Portal',
    description: 'Client project',
    avatarUrl: '',
    organizationName: 'acme',
    updatedAt: '2026-01-01',
  );

  final progress = const ProgressCalculator().calculate([
    TaskStatusInput(status: TaskWorkflowStatus.done),
    TaskStatusInput(status: TaskWorkflowStatus.inReview),
    TaskStatusInput(status: TaskWorkflowStatus.inProgress),
    TaskStatusInput(status: TaskWorkflowStatus.todo),
  ]);

  return PortalSnapshot(
    workspace: workspace,
    progress: progress,
    tasks: const [
      FeatureTask(
        id: '1',
        title: 'Auth flow',
        teamName: 'Core',
        status: TaskWorkflowStatus.inReview,
        priority: 'high',
        assigneeLogins: ['dev1'],
        updatedAt: '2026-01-10',
      ),
    ],
    milestones: const [
      MilestoneItem(
        id: 'm1',
        title: 'MVP',
        state: 'open',
        dueDate: '2026-02-01',
        openIssueCount: 2,
        closedIssueCount: 3,
      ),
    ],
    teams: const [
      ProjectTeam(
        id: 't1',
        name: 'Core',
        avatarUrl: '',
        membersCount: 1,
        members: [
          TeamMember(
            id: '1',
            name: 'Dev One',
            login: 'dev1',
            avatarUrl: '',
            role: 'Developer',
            isTeamLead: true,
          ),
        ],
      ),
    ],
    announcements: const [
      AnnouncementItem(
        id: 'a1',
        title: 'Sprint update',
        body: 'On track',
        createdByName: 'PM',
        createdAtLabel: 'Jan 1',
        pinned: true,
      ),
    ],
  );
}

Stakeholder sampleStakeholder({List<String> workspaceIds = const ['ws-1']}) {
  return StakeholderModel(
    email: 'client@example.com',
    displayName: 'Client',
    photoUrl: '',
    workspaceIds: workspaceIds,
    active: true,
    notificationsEnabled: true,
  );
}
