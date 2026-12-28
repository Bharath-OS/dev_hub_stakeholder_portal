/// Firestore field names used by the DevHub backend.
///
/// Several workspace and team fields contain spaces. Keep these strings aligned
/// with the existing contract; do not rename them in the portal alone.
class FirestoreFields {
  FirestoreFields._();

  static const String workspaceName = 'Name';
  static const String workspaceDescription = 'Description';
  static const String workspaceAvatarUrl = 'Avatar Url';
  static const String workspaceAvatarUrlLegacy = 'avatarUrl';
  static const String workspaceOrganizationName = 'Organization Name';
  static const String workspaceUpdatedAt = 'Updated At';
  static const String workspaceUpdatedAtLegacy = 'updatedAt';
  static const String workspaceId = 'Id';
  static const String adminUids = 'adminUids';
  static const String adminId = 'Admin Id';

  static const String memberName = 'member_name';
  static const String memberLogin = 'login';
  static const String memberAvatarUrl = 'avatar_url';
  static const String memberRole = 'role';
  static const String memberId = 'id';
  static const String memberTeamIds = 'team_ids';

  static const String teamName = 'name';
  static const String teamNameLegacy = 'team name';
  static const String teamAvatarUrl = 'avatar url';
  static const String teamMembersCount = 'members count';
  static const String teamMembersCountLegacy = 'members_count';
  static const String teamMemberIds = 'member ids';
  static const String teamMemberIdsLegacy = 'members';
  static const String teamLeadIds = 'team lead ids';
  static const String teamLeadIdsLegacy = 'team leads';
}
