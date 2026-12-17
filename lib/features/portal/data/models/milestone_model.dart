import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/milestone_item.dart';

class MilestoneModel extends MilestoneItem {
  const MilestoneModel({
    required super.id,
    required super.title,
    required super.state,
    required super.dueDate,
    required super.openIssueCount,
    required super.closedIssueCount,
    super.isOverdue = false,
  });

  factory MilestoneModel.fromFirestore(String id, Map<String, dynamic> data) {
    final open = (data['openIssueCount'] as num?)?.toInt() ?? 0;
    final closed = (data['closedIssueCount'] as num?)?.toInt() ?? 0;
    final state = data['state'] as String? ?? 'open';
    final dueDate = data['dueDate'] as String?;
    return MilestoneModel(
      id: data['id'] as String? ?? id,
      title: data['title'] as String? ?? 'Milestone',
      state: state,
      dueDate: dueDate,
      openIssueCount: open,
      closedIssueCount: closed,
      isOverdue: _isOverdue(dueDate, state),
    );
  }

  static bool _isOverdue(String? dueDate, String state) {
    if (state != 'open' || dueDate == null) return false;
    final parsed = DateTime.tryParse(dueDate);
    if (parsed == null) return false;
    final today = DateTime.now();
    final due = DateTime(parsed.year, parsed.month, parsed.day);
    final now = DateTime(today.year, today.month, today.day);
    return due.isBefore(now);
  }
}