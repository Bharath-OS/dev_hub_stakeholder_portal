import 'package:equatable/equatable.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/task_status.dart';

class LinkedPr extends Equatable {
  const LinkedPr({
    required this.number,
    required this.htmlUrl,
    required this.state,
    required this.merged,
  });

  final int number;
  final String htmlUrl;
  final String state;
  final bool merged;

  @override
  List<Object?> get props => [number, htmlUrl, state, merged];
}

class FeatureTask extends Equatable {
  const FeatureTask({
    required this.id,
    required this.title,
    required this.teamName,
    required this.status,
    required this.priority,
    required this.assigneeLogins,
    required this.updatedAt,
    this.dueDate,
    this.isOverdue = false,
    this.linkedPr,
  });

  final String id;
  final String title;
  final String teamName;
  final TaskWorkflowStatus status;
  final String? priority;
  final List<String> assigneeLogins;
  final String? updatedAt;
  final String? dueDate;
  final bool isOverdue;
  final LinkedPr? linkedPr;

  @override
  List<Object?> get props => [
        id,
        title,
        teamName,
        status,
        priority,
        assigneeLogins,
        updatedAt,
        dueDate,
        isOverdue,
        linkedPr,
      ];
}