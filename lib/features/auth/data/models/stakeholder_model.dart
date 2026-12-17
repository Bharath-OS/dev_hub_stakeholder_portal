import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/entities/stakeholder.dart';

class StakeholderModel extends Stakeholder {
  const StakeholderModel({
    required super.email,
    required super.displayName,
    required super.photoUrl,
    required super.workspaceIds,
    required super.active,
    required super.notificationsEnabled,
    super.authUid,
    super.fcmTokens = const [],
    super.role = 'stakeholder',
  });

  factory StakeholderModel.fromFirestore(String docId, Map<String, dynamic> data) {
    return StakeholderModel(
      email: (data['email'] as String? ?? docId).toLowerCase(),
      displayName: data['displayName'] as String? ?? '',
      photoUrl: data['photoUrl'] as String? ?? '',
      workspaceIds: List<String>.from(data['workspaceIds'] as List? ?? const []),
      active: data['active'] as bool? ?? true,
      notificationsEnabled: data['notificationsEnabled'] as bool? ?? true,
      authUid: data['authUid'] as String?,
      fcmTokens: List<String>.from(data['fcmTokens'] as List? ?? const []),
      role: data['role'] as String? ?? 'stakeholder',
    );
  }

  Map<String, dynamic> toSyncPayload({
    required String authUid,
    required String displayName,
    required String photoUrl,
  }) {
    return {
      'authUid': authUid,
      'displayName': displayName,
      'photoUrl': photoUrl,
      'lastLoginAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}