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
    final avatar = data['avatar url'] as String? ?? '';
    final membersCount = (data['members count'] as num?)?.toInt() ??
        (data['members_count'] as num?)?.toInt() ??
        0;
  final name = data['name'] as String? ?? data['team name'] as String? ?? 'Team';
    return TeamModel(
      id: id,
      name: name,
      avatarUrl: avatar,
      membersCount: membersCount,
      members: const [],
    );
  }
}