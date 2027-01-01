import 'package:equatable/equatable.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/task_status.dart';

class ProgressResult extends Equatable {
  const ProgressResult({
    required this.percent,
    required this.label,
    required this.doneCount,
    required this.inReviewCount,
    required this.inProgressCount,
    required this.todoCount,
    required this.total,
    required this.overdueCount,
  });

  final int percent;
  final String label;
  final int doneCount;
  final int inReviewCount;
  final int inProgressCount;
  final int todoCount;
  final int total;
  final int overdueCount;

  @override
  List<Object?> get props => [
    percent,
    label,
    doneCount,
    inReviewCount,
    inProgressCount,
    todoCount,
    total,
    overdueCount,
  ];
}

class ProgressCalculator {
  const ProgressCalculator();

  /// In-review tasks count as this fraction of a completed task.
  static const double inReviewCredit = 0.5;

  static String get inReviewCreditLabel {
    final percent = (inReviewCredit * 100).round();
    return 'Includes $percent% credit for in-review';
  }

  ProgressResult calculate(List<TaskStatusInput> tasks) {
    final total = tasks.length;
    if (total == 0) {
      return const ProgressResult(
        percent: 0,
        label: 'No tasks yet',
        doneCount: 0,
        inReviewCount: 0,
        inProgressCount: 0,
        todoCount: 0,
        total: 0,
        overdueCount: 0,
      );
    }

    var done = 0;
    var review = 0;
    var inProgress = 0;
    var todo = 0;
    var overdue = 0;

    for (final task in tasks) {
      switch (task.status) {
        case TaskWorkflowStatus.done:
          done++;
        case TaskWorkflowStatus.inReview:
          review++;
        case TaskWorkflowStatus.inProgress:
          inProgress++;
        case TaskWorkflowStatus.todo:
          todo++;
      }
      if (task.isOverdue) {
        overdue++;
      }
    }

    final ratio = ((done + inReviewCredit * review) / total).clamp(0.0, 1.0);
    final percent = (ratio * 100).round();

    return ProgressResult(
      percent: percent,
      label: '$done of $total tasks done',
      doneCount: done,
      inReviewCount: review,
      inProgressCount: inProgress,
      todoCount: todo,
      total: total,
      overdueCount: overdue,
    );
  }
}

class TaskStatusInput extends Equatable {
  const TaskStatusInput({required this.status, this.isOverdue = false});

  final TaskWorkflowStatus status;
  final bool isOverdue;

  @override
  List<Object?> get props => [status, isOverdue];
}
