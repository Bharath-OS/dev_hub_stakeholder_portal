import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/task_status.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/progress_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const calculator = ProgressCalculator();

  test('returns empty state when no tasks', () {
    final result = calculator.calculate([]);
    expect(result.percent, 0);
    expect(result.label, 'No tasks yet');
    expect(result.total, 0);
  });

  test('applies in-review half weight', () {
    final result = calculator.calculate([
      const TaskStatusInput(status: TaskWorkflowStatus.done),
      const TaskStatusInput(status: TaskWorkflowStatus.inReview),
      const TaskStatusInput(status: TaskWorkflowStatus.todo),
      const TaskStatusInput(status: TaskWorkflowStatus.todo),
    ]);
    expect(result.percent, 38);
    expect(result.label, '1 of 4 tasks done');
    expect(result.inReviewCount, 1);
  });

  test('clamps ratio between 0 and 1', () {
    final result = calculator.calculate(
      List.generate(
        4,
        (_) => const TaskStatusInput(status: TaskWorkflowStatus.done),
      ),
    );
    expect(result.percent, 100);
  });

  test('counts overdue tasks', () {
    final result = calculator.calculate([
      const TaskStatusInput(
        status: TaskWorkflowStatus.inProgress,
        isOverdue: true,
      ),
    ]);
    expect(result.overdueCount, 1);
  });
}