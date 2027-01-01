import 'package:dev_hub_stakeholder_portal/features/portal/domain/announcement_sort.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/announcement_item.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  AnnouncementItem item({
    required String id,
    required bool pinned,
    DateTime? createdAt,
  }) {
    return AnnouncementItem(
      id: id,
      title: id,
      body: '',
      createdByName: 'Team',
      createdAtLabel: createdAt?.toIso8601String() ?? '',
      createdAt: createdAt,
      pinned: pinned,
    );
  }

  test('sorts pinned updates first, then newest timestamp', () {
    final items = [
      item(id: 'old', pinned: false, createdAt: DateTime.utc(2026, 1, 1)),
      item(id: 'new', pinned: false, createdAt: DateTime.utc(2026, 3, 1)),
      item(id: 'pin', pinned: true, createdAt: DateTime.utc(2025, 1, 1)),
    ]..sort(compareAnnouncements);

    expect(items.map((item) => item.id), ['pin', 'new', 'old']);
  });
}
