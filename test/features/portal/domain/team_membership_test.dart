import 'package:dev_hub_stakeholder_portal/features/portal/domain/team_membership.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('matches a member listed on the team', () {
    expect(
      memberBelongsToTeam(
        teamId: 'team-1',
        memberDocId: '42',
        memberData: const {'id': '42'},
        teamMemberIds: {'42'},
      ),
      isTrue,
    );
  });

  test('does not include every member when the team has no member ids', () {
    expect(
      memberBelongsToTeam(
        teamId: 'team-1',
        memberDocId: '42',
        memberData: const {
          'id': '42',
          'team_ids': ['team-2'],
        },
        teamMemberIds: {},
      ),
      isFalse,
    );
  });

  test('falls back to member team_ids when the team list is empty', () {
    expect(
      memberBelongsToTeam(
        teamId: 'team-1',
        memberDocId: '42',
        memberData: const {
          'id': '42',
          'team_ids': ['team-1'],
        },
        teamMemberIds: {},
      ),
      isTrue,
    );
  });
}
