import 'package:dev_hub_stakeholder_portal/core/di/providers.dart';
import 'package:dev_hub_stakeholder_portal/core/error/failures.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/repositories/portal_repository.dart';
import 'package:dev_hub_stakeholder_portal/features/projects/domain/entities/workspace_summary.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum PortalStatus { initial, loading, success, empty, error }

class PortalViewState {
  const PortalViewState({
    required this.status,
    required this.data,
    required this.workspaceSummaries,
    required this.failureMessage,
  });

  final PortalStatus status;
  final PortalData? data;
  final List<WorkspaceSummary> workspaceSummaries;
  final String? failureMessage;

  PortalViewState copyWith({
    PortalStatus? status,
    PortalData? data,
    List<WorkspaceSummary>? workspaceSummaries,
    String? failureMessage,
    bool clearData = false,
    bool clearFailure = false,
  }) {
    return PortalViewState(
      status: status ?? this.status,
      data: clearData ? null : (data ?? this.data),
      workspaceSummaries: workspaceSummaries ?? this.workspaceSummaries,
      failureMessage: clearFailure ? null : (failureMessage ?? this.failureMessage),
    );
  }
}

class PortalNotifier extends Notifier<PortalViewState> {
  @override
  PortalViewState build() {
    return const PortalViewState(
      status: PortalStatus.initial,
      data: null,
      workspaceSummaries: [],
      failureMessage: null,
    );
  }

  Future<void> loadWorkspaces(List<String> workspaceIds) async {
    final repository = ref.read(portalRepositoryProvider);
    final result = await repository.listWorkspaceSummaries(workspaceIds);
    result.fold(
      (failure) {
        state = state.copyWith(
          workspaceSummaries: const [],
          failureMessage: failure.message,
        );
      },
      (summaries) {
        state = state.copyWith(workspaceSummaries: summaries, clearFailure: true);
      },
    );
  }

  Future<void> loadPortal(String workspaceId) async {
    final sameWorkspace = state.data?.workspace.id == workspaceId;
    state = state.copyWith(
      status: PortalStatus.loading,
      clearFailure: true,
      clearData: !sameWorkspace,
    );

    final repository = ref.read(portalRepositoryProvider);
    final result = await repository.loadPortal(workspaceId);
    result.fold(
      (failure) {
        final keepData = state.data?.workspace.id == workspaceId;
        state = state.copyWith(
          status: PortalStatus.error,
          clearData: !keepData,
          failureMessage: _mapFailure(failure),
        );
      },
      (data) {
        state = state.copyWith(
          status: PortalStatus.success,
          data: data,
          clearFailure: true,
        );
      },
    );
  }

  String _mapFailure(Failure failure) {
    if (failure is NotFoundFailure) {
      return 'This project isn\'t available.';
    }
    if (failure is UnauthorizedFailure) {
      return 'You don\'t have access to this project.';
    }
    return failure.message;
  }
}

final portalNotifierProvider =
    NotifierProvider<PortalNotifier, PortalViewState>(PortalNotifier.new);