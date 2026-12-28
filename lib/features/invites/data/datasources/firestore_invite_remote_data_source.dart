import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/data/datasources/invite_remote_data_source.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/data/models/workspace_invite_model.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/entities/invite_status.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirestoreInviteRemoteDataSource implements InviteRemoteDataSource {
  FirestoreInviteRemoteDataSource(this._firestore, this._auth);

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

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

  DocumentReference<Map<String, dynamic>> _accessRef(
    String workspaceId,
    String uid,
  ) {
    return _firestore
        .collection('Workspaces')
        .doc(workspaceId)
        .collection('StakeholderAccess')
        .doc(uid);
  }

  @override
  Future<List<WorkspaceInviteModel>> listForEmail(String email) async {
    final query = await _firestore
        .collectionGroup('Stakeholders')
        .where('email', isEqualTo: email)
        .get();

    final invites = <WorkspaceInviteModel>[];
    for (final doc in query.docs) {
      final segments = doc.reference.path.split('/');
      if (segments.length != 4 ||
          segments[0] != 'Workspaces' ||
          segments[2] != 'Stakeholders') {
        continue;
      }
      final invite = WorkspaceInviteModel.fromFirestore(
        workspaceId: segments[1],
        docId: doc.id,
        data: doc.data(),
      );
      try {
        await ensureReportAccess(invite);
      } catch (_) {
        // One access write must not hide the rest of the invitation list.
      }
      invites.add(invite);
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
    return WorkspaceInviteModel.fromFirestore(
      workspaceId: workspaceId,
      docId: snap.id,
      data: snap.data()!,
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
    });
    var updated = await getInvite(
      workspaceId: workspaceId,
      inviteId: inviteId,
    );
    updated ??= await getInvite(workspaceId: workspaceId, inviteId: inviteId);
    if (updated == null) {
      throw StateError('Invitation disappeared after response.');
    }
    await ensureReportAccess(updated);
    return updated;
  }

  @override
  Future<void> ensureReportAccess(WorkspaceInviteModel invite) async {
    final user = _auth.currentUser;
    if (user == null || invite.status != InviteStatus.accepted) return;
    if (invite.linkedAuthUid != user.uid) return;
    if (invite.email != (user.email ?? '').trim().toLowerCase()) return;

    await _accessRef(invite.workspaceId, user.uid).set({
      'stakeholderId': invite.id,
      'email': invite.email,
      'linkedAuthUid': user.uid,
    });
  }
}
