import 'package:equatable/equatable.dart';

class ProjectCard extends Equatable {
  const ProjectCard({
    required this.id,
    required this.name,
    required this.avatarUrl,
    required this.adminNames,
    required this.progressPercent,
    required this.progressLabel,
    this.organizationName = '',
    this.updatedAtLabel = '',
    this.overdueCount = 0,
  });

  final String id;
  final String name;
  final String avatarUrl;
  final List<String> adminNames;
  final int progressPercent;
  final String progressLabel;
  final String organizationName;
  final String updatedAtLabel;
  final int overdueCount;

  String get adminLabel {
    if (adminNames.isEmpty) return 'Admin not listed';
    if (adminNames.length == 1) return adminNames.first;
    if (adminNames.length == 2) return '${adminNames[0]} and ${adminNames[1]}';
    return '${adminNames.take(2).join(', ')} and ${adminNames.length - 2} more';
  }

  @override
  List<Object?> get props => [
    id,
    name,
    avatarUrl,
    adminNames,
    progressPercent,
    progressLabel,
    organizationName,
    updatedAtLabel,
    overdueCount,
  ];
}
