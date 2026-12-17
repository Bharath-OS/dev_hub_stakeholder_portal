import 'package:dev_hub_stakeholder_portal/features/portal/data/models/task_model.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/task_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses spaced and legacy field names', () {
    final model = TaskModel.fromFirestore(
      id: '12',
      teamName: 'Core',
      data: {
        'title': 'Feature',
        'state': 'in_review',
        'assignee': 'dev1, dev2',
        'linked_pr': {
          'number': 5,
          'html_url': 'https://example.com',
          'state': 'open',
          'merged': false,
        },
        'updated_at': '2026-01-01T00:00:00.000Z',
        'priority': 'critical',
      },
    );

    expect(model.status, TaskWorkflowStatus.inReview);
    expect(model.assigneeLogins, ['dev1', 'dev2']);
    expect(model.linkedPr?.number, 5);
  });

  test('maps unknown states to todo', () {
    final model = TaskModel.fromFirestore(
      id: '1',
      teamName: 'Core',
      data: {'title': 'X', 'state': 'unknown'},
    );
    expect(model.status, TaskWorkflowStatus.todo);
  });
}