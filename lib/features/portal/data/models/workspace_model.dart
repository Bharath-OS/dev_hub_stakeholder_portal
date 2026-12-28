import 'package:dev_hub_stakeholder_portal/core/constants/app_copy.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/firestore_fields.dart';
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
    final avatar =
        data[FirestoreFields.workspaceAvatarUrl] as String? ??
        data[FirestoreFields.workspaceAvatarUrlLegacy] as String? ??
        '';
    return WorkspaceModel(
      id: data[FirestoreFields.workspaceId] as String? ?? id,
      name:
          data[FirestoreFields.workspaceName] as String? ??
          AppCopy.unnamedProject,
      description: data[FirestoreFields.workspaceDescription] as String? ?? '',
      avatarUrl: avatar,
      organizationName:
          data[FirestoreFields.workspaceOrganizationName] as String? ?? '',
      updatedAt:
          data[FirestoreFields.workspaceUpdatedAt] as String? ??
          data[FirestoreFields.workspaceUpdatedAtLegacy] as String?,
    );
  }
}
