import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/workspace_overview.dart';

class WorkspaceModel extends WorkspaceOverview {
  const WorkspaceModel({
    required super.id,
    required super.name,
    required super.description,
    required super.avatarUrl,
    required super.organizationName,
    required super.updatedAt,
  });

  factory WorkspaceModel.fromFirestore(String id, Map<String, dynamic> data) {
    final avatar = data['Avatar Url'] as String? ??
        data['avatarUrl'] as String? ??
        '';
    return WorkspaceModel(
      id: data['Id'] as String? ?? id,
      name: data['Name'] as String? ?? 'Unnamed project',
      description: data['Description'] as String? ?? '',
      avatarUrl: avatar,
      organizationName: data['Organization Name'] as String? ?? '',
      updatedAt:
          data['Updated At'] as String? ?? data['updatedAt'] as String?,
    );
  }
}