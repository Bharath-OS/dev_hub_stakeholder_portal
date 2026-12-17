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
    final login = data['login'] as String? ?? '';
    return MemberModel(
      id: data['id'] as String? ?? id,
      name: data['member_name'] as String? ?? login,
      login: login,
      avatarUrl: data['avatar_url'] as String? ?? '',
      role: data['role'] as String? ?? 'Developer',
      isTeamLead: teamLeadIds.contains(id) || teamLeadIds.contains(login),
    );
  }
}