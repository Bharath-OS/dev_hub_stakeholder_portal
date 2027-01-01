import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_copy.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/announcement_item.dart';
import 'package:dev_hub_stakeholder_portal/core/utils/portal_dates.dart';

class AnnouncementModel extends AnnouncementItem {
  const AnnouncementModel({
    required super.id,
    required super.title,
    required super.body,
    required super.createdByName,
    required super.createdAtLabel,
    required super.pinned,
    super.createdAt,
  });

  factory AnnouncementModel.fromFirestore(
    String id,
    Map<String, dynamic> data,
  ) {
    final createdAt = _parseCreatedAt(data['createdAt']);
    final label = createdAt == null
        ? ''
        : PortalDates.formatDateTime(createdAt);

    return AnnouncementModel(
      id: id,
      title: data['title'] as String? ?? '',
      body: data['body'] as String? ?? '',
      createdByName:
          data['createdByName'] as String? ??
          AppCopy.announcementAuthorFallback,
      createdAtLabel: label,
      createdAt: createdAt,
      pinned: data['pinned'] as bool? ?? false,
    );
  }

  static DateTime? _parseCreatedAt(dynamic raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    if (raw is String) return DateTime.tryParse(raw);
    return null;
  }
}
