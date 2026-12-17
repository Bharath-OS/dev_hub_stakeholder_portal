import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/data/datasources/stakeholders_remote_data_source.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/data/models/stakeholder_model.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/entities/auth_user.dart';

class FirestoreStakeholdersRemoteDataSource
    implements StakeholdersRemoteDataSource {
  FirestoreStakeholdersRemoteDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('Stakeholders');

  @override
  Future<StakeholderModel?> getByEmail(String email) async {
    final doc = await _collection.doc(email).get();
    if (!doc.exists || doc.data() == null) return null;
    return StakeholderModel.fromFirestore(doc.id, doc.data()!);
  }

  @override
  Future<void> syncAfterLogin({
    required String email,
    required AuthUser user,
  }) async {
    final model = StakeholderModel(
      email: email,
      displayName: user.displayName,
      photoUrl: user.photoUrl,
      workspaceIds: const [],
      active: true,
      notificationsEnabled: true,
    );
    await _collection.doc(email).set(
          model.toSyncPayload(
            authUid: user.uid,
            displayName: user.displayName,
            photoUrl: user.photoUrl,
          ),
          SetOptions(merge: true),
        );
  }
}