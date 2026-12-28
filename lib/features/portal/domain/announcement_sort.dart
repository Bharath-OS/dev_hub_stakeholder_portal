import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/announcement_item.dart';

/// Pinned updates first, then newest `createdAt`. Items without a timestamp sort last.
int compareAnnouncements(AnnouncementItem a, AnnouncementItem b) {
  if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
  final aTime = a.createdAt;
  final bTime = b.createdAt;
  if (aTime == null && bTime == null) return 0;
  if (aTime == null) return 1;
  if (bTime == null) return -1;
  return bTime.compareTo(aTime);
}
