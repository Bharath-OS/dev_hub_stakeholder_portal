import 'package:equatable/equatable.dart';

class WorkspaceOverview extends Equatable {
  const WorkspaceOverview({
    required this.id,
    required this.name,
    required this.description,
    required this.avatarUrl,
    required this.organizationName,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String description;
  final String avatarUrl;
  final String organizationName;
  final String? updatedAt;

  @override
  List<Object?> get props =>
      [id, name, description, avatarUrl, organizationName, updatedAt];
}