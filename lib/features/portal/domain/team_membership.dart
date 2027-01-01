import 'package:dev_hub_stakeholder_portal/core/constants/firestore_fields.dart';

/// Decides whether a workspace member belongs on a team in the stakeholder report.
///
/// Team docs list GitHub ids in `member ids`. When that list is missing, fall
/// back to the member's `team_ids`. An empty membership must not include every
/// workspace member.
bool memberBelongsToTeam({
  required String teamId,
  required String memberDocId,
  required Map<String, dynamic> memberData,
  required Set<String> teamMemberIds,
}) {
  final memberId = (memberData[FirestoreFields.memberId] ?? memberDocId)
      .toString();
  if (teamMemberIds.isNotEmpty) {
    return teamMemberIds.contains(memberDocId) ||
        teamMemberIds.contains(memberId);
  }

  final teamIds = memberData[FirestoreFields.memberTeamIds];
  if (teamIds is! List) return false;
  return teamIds.map((id) => id.toString()).contains(teamId);
}
