import 'package:dev_hub_stakeholder_portal/core/constants/app_copy.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/feature_task.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/task_status.dart';

class TaskModel extends FeatureTask {
  const TaskModel({
    required super.id,
    required super.title,
    required super.teamName,
    required super.status,
    required super.priority,
    required super.assigneeLogins,
    required super.updatedAt,
    super.dueDate,
    super.isOverdue = false,
    super.linkedPr,
  });

  factory TaskModel.fromFirestore({
    required String id,
    required Map<String, dynamic> data,
    required String teamName,
  }) {
    final assigneesRaw = data['assignees'];
    List<String> assignees;
    if (assigneesRaw is List) {
      assignees = assigneesRaw.map((e) => e.toString()).toList();
    } else if (data['assignee'] is String) {
      assignees = (data['assignee'] as String)
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    } else {
      assignees = const [];
    }

    LinkedPr? linkedPr;
    final pr = data['linked_pr'] ?? data['linkedPr'];
    if (pr is Map<String, dynamic>) {
      linkedPr = LinkedPr(
        number: (pr['number'] as num?)?.toInt() ?? 0,
        htmlUrl: pr['html_url'] as String? ?? '',
        state: pr['state'] as String? ?? 'open',
        merged: pr['merged'] as bool? ?? false,
      );
    }

    final status = mapFirestoreTaskState(data['state'] as String?);
    final dueDate = data['dueDate'] as String? ?? data['due_date'] as String?;
    final updatedAt =
        data['updated_at'] as String? ?? data['updatedAt'] as String?;

    return TaskModel(
      id: id,
      title: data['title'] as String? ?? 'Untitled',
      teamName: teamName,
      status: status,
      priority: _priority(data['priority']),
      assigneeLogins: assignees,
      updatedAt: updatedAt,
      dueDate: dueDate,
      isOverdue: _isOverdue(dueDate, status),
      linkedPr: linkedPr,
    );
  }

  static String _priority(dynamic raw) {
    final value = raw?.toString().trim() ?? '';
    return value.isEmpty ? AppCopy.defaultPriority : value;
  }

  static bool _isOverdue(String? dueDate, TaskWorkflowStatus status) {
    if (dueDate == null || status == TaskWorkflowStatus.done) return false;
    final parsed = DateTime.tryParse(dueDate);
    if (parsed == null) return false;
    final today = DateTime.now();
    final due = DateTime(parsed.year, parsed.month, parsed.day);
    final now = DateTime(today.year, today.month, today.day);
    return due.isBefore(now);
  }
}
