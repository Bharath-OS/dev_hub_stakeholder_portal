import 'package:equatable/equatable.dart';

class MilestoneItem extends Equatable {
  const MilestoneItem({
    required this.id,
    required this.title,
    required this.state,
    required this.dueDate,
    required this.openIssueCount,
    required this.closedIssueCount,
    this.isOverdue = false,
  });

  final String id;
  final String title;
  final String state;
  final String? dueDate;
  final int openIssueCount;
  final int closedIssueCount;
  final bool isOverdue;

  int get totalIssues => openIssueCount + closedIssueCount;

  int get progressPercent {
    if (totalIssues == 0) return 0;
    return ((closedIssueCount / totalIssues) * 100).round();
  }

  @override
  List<Object?> get props => [
        id,
        title,
        state,
        dueDate,
        openIssueCount,
        closedIssueCount,
        isOverdue,
      ];
}