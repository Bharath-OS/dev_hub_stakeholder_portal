import 'package:dev_hub_stakeholder_portal/features/projects/domain/entities/project_card.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  ProjectCard card(List<String> admins) {
    return ProjectCard(
      id: 'ws-1',
      name: 'Acme',
      avatarUrl: '',
      adminNames: admins,
      progressPercent: 40,
      progressLabel: '2 of 5 tasks done',
    );
  }

  test('formats admin names for one, two, and many admins', () {
    expect(card(const []).adminLabel, 'Admin not listed');
    expect(card(const ['Ada']).adminLabel, 'Ada');
    expect(card(const ['Ada', 'Lin']).adminLabel, 'Ada and Lin');
    expect(
      card(const ['Ada', 'Lin', 'Noor']).adminLabel,
      'Ada, Lin and 1 more',
    );
  });
}
