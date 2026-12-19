import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/data/datasources/invite_remote_data_source.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/data/models/workspace_invite_model.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/invite_status.dart';

class FirestoreInviteRemoteDataSource implements InviteRemoteDataSource {
  FirestoreInviteRemoteDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _inviteRef(
    String workspaceId,
    String inviteId,
  ) {
    return _firestore
        .collection('Workspaces')
        .doc(workspaceId)
        .collection('Stakeholders')
        .doc(inviteId);
  }

  Future<String> _workspaceName(String workspaceId) async {
    final snap = await _firestore.collection('Workspaces').doc(workspaceId).get();
    final data = snap.data();
    if (data == null) return 'Project';
    return data['Name'] as String? ?? 'Project';
  }

  @override
  Future<List<WorkspaceInviteModel>> listForEmail(String email) async {
    final query = await _firestore
        .collectionGroup('Stakeholders')
        .where('email', isEqualTo: email)
        .get();

    final invites = <WorkspaceInviteModel>[];
    for (final doc in query.docs) {
      final workspaceId = doc.reference.parent.parent?.id;
      if (workspaceId == null) continue;
      // Member docs also live under Workspaces/{id}/Members, not Stakeholders.
      // Team member subcollections are named Members, so collectionGroup
      // Stakeholders only returns workspace stakeholder invites.
      final name = await _workspaceName(workspaceId);
      invites.add(
        WorkspaceInviteModel.fromFirestore(
          workspaceId: workspaceId,
          docId: doc.id,
          data: doc.data(),
          workspaceName: name,
        ),
      );
    }
    return invites;
  }

  @override
  Future<WorkspaceInviteModel?> getInvite({
    required String workspaceId,
    required String inviteId,
  }) async {
    final snap = await _inviteRef(workspaceId, inviteId).get();
    if (!snap.exists || snap.data() == null) return null;
    final name = await _workspaceName(workspaceId);
    return WorkspaceInviteModel.fromFirestore(
      workspaceId: workspaceId,
      docId: snap.id,
      data: snap.data()!,
      workspaceName: name,
    );
  }

  @override
  Future<WorkspaceInviteModel> respond({
    required String workspaceId,
    required String inviteId,
    required InviteStatus status,
    required String linkedAuthUid,
  }) async {
    final ref = _inviteRef(workspaceId, inviteId);
    await ref.update({
      'status': inviteStatusValue(status),
      'respondedAt': FieldValue.serverTimestamp(),
      if (status == InviteStatus.accepted) 'linkedAuthUid': linkedAuthUid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    final updated = await getInvite(workspaceId: workspaceId, inviteId: inviteId);
    if (updated == null) {
      throw StateError('Invitation disappeared after response.');
    }
    return updated;
  }
}