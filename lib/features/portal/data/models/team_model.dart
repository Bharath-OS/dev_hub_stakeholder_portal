import 'package:dev_hub_stakeholder_portal/core/constants/app_copy.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/firestore_fields.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/team_member.dart';

class TeamModel extends ProjectTeam {
  const TeamModel({
    required super.id,
    required super.name,
    required super.avatarUrl,
    required super.membersCount,
    required super.members,
  });

  factory TeamModel.fromFirestore(String id, Map<String, dynamic> data) {
    final avatar = data[FirestoreFields.teamAvatarUrl] as String? ?? '';
    final membersCount =
        (data[FirestoreFields.teamMembersCount] as num?)?.toInt() ??
        (data[FirestoreFields.teamMembersCountLegacy] as num?)?.toInt() ??
        0;
    final name =
        data[FirestoreFields.teamName] as String? ??
        data[FirestoreFields.teamNameLegacy] as String? ??
        AppCopy.teamFallback;
    return TeamModel(
      id: id,
      name: name,
      avatarUrl: avatar,
      membersCount: membersCount,
      members: const [],
    );
  }
}
