import 'package:dev_hub_stakeholder_portal/core/utils/portal_dates.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('formats a date-only value without a time', () {
    expect(PortalDates.format('2026-01-01'), '1 Jan 2026');
  });

  test('formats an ISO timestamp with a readable time', () {
    final raw = DateTime(2026, 12, 20, 22, 36).toIso8601String();
    expect(PortalDates.format(raw), '20 Dec 2026, 10:36 PM');
  });

  test('returns empty for missing values and keeps unparseable text', () {
    expect(PortalDates.format(null), '');
    expect(PortalDates.format('  '), '');
    expect(PortalDates.format('soon'), 'soon');
  });
}
