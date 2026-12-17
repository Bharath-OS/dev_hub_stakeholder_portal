import 'package:equatable/equatable.dart';

class WorkspaceSummary extends Equatable {
  const WorkspaceSummary({
    required this.id,
    required this.name,
    required this.organizationName,
    required this.avatarUrl,
    required this.teamCount,
  });

  final String id;
  final String name;
  final String organizationName;
  final String avatarUrl;
  final int teamCount;

  @override
  List<Object?> get props =>
      [id, name, organizationName, avatarUrl, teamCount];
}