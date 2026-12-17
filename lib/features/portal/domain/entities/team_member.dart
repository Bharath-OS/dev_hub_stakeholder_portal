import 'package:equatable/equatable.dart';

class TeamMember extends Equatable {
  const TeamMember({
    required this.id,
    required this.name,
    required this.login,
    required this.avatarUrl,
    required this.role,
    required this.isTeamLead,
  });

  final String id;
  final String name;
  final String login;
  final String avatarUrl;
  final String role;
  final bool isTeamLead;

  @override
  List<Object?> get props => [id, name, login, avatarUrl, role, isTeamLead];
}

class ProjectTeam extends Equatable {
  const ProjectTeam({
    required this.id,
    required this.name,
    required this.avatarUrl,
    required this.membersCount,
    required this.members,
  });

  final String id;
  final String name;
  final String avatarUrl;
  final int membersCount;
  final List<TeamMember> members;

  @override
  List<Object?> get props => [id, name, avatarUrl, membersCount, members];
}