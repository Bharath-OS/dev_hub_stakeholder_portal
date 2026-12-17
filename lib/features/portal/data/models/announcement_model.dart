import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/announcement_item.dart';
import 'package:intl/intl.dart';

class AnnouncementModel extends AnnouncementItem {
  const AnnouncementModel({
    required super.id,
    required super.title,
    required super.body,
    required super.createdByName,
    required super.createdAtLabel,
    required super.pinned,
  });

  factory AnnouncementModel.fromFirestore(String id, Map<String, dynamic> data) {
    final createdAt = data['createdAt'];
    String label = '';
    if (createdAt is Timestamp) {
      label = DateFormat.yMMMd().format(createdAt.toDate());
    } else if (createdAt is String) {
      final parsed = DateTime.tryParse(createdAt);
      label = parsed != null ? DateFormat.yMMMd().format(parsed) : createdAt;
    }

    return AnnouncementModel(
      id: id,
      title: data['title'] as String? ?? '',
      body: data['body'] as String? ?? '',
      createdByName: data['createdByName'] as String? ?? 'Team',
      createdAtLabel: label,
      pinned: data['pinned'] as bool? ?? false,
    );
  }
}