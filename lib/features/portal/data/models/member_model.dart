import 'package:dev_hub_stakeholder_portal/core/constants/app_copy.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/firestore_fields.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/team_member.dart';

class MemberModel extends TeamMember {
  const MemberModel({
    required super.id,
    required super.name,
    required super.login,
    required super.avatarUrl,
    required super.role,
    required super.isTeamLead,
  });

  factory MemberModel.fromFirestore(
    String id,
    Map<String, dynamic> data, {
    required Set<String> teamLeadIds,
  }) {
    final login = data[FirestoreFields.memberLogin] as String? ?? '';
    return MemberModel(
      id: data[FirestoreFields.memberId] as String? ?? id,
      name: data[FirestoreFields.memberName] as String? ?? login,
      login: login,
      avatarUrl: data[FirestoreFields.memberAvatarUrl] as String? ?? '',
      role:
          data[FirestoreFields.memberRole] as String? ?? AppCopy.developerRole,
      isTeamLead: teamLeadIds.contains(id) || teamLeadIds.contains(login),
    );
  }
}
