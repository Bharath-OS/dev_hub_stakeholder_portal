import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dev_hub_stakeholder_portal/core/network/connectivity_service.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/data/datasources/firebase_auth_remote_data_source.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/data/datasources/firestore_stakeholders_remote_data_source.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/data/datasources/stakeholders_remote_data_source.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/repositories/auth_repository.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/usecases/sign_in_with_google.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/usecases/sign_out.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/data/datasources/firestore_invite_remote_data_source.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/data/datasources/invite_remote_data_source.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/data/repositories/invite_repository_impl.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/repositories/invite_repository.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/usecases/accept_invite.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/usecases/decline_invite.dart';
import 'package:dev_hub_stakeholder_portal/features/invites/domain/usecases/resolve_invite_link.dart';
import 'package:dev_hub_stakeholder_portal/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:dev_hub_stakeholder_portal/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/data/repositories/portal_repository_impl.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/repositories/portal_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('SharedPreferences must be overridden in main');
});

final connectivityServiceProvider = Provider<ConnectivityService>((ref) {
  return ConnectivityPlusService(connectivity: Connectivity());
});

final onlineStatusProvider = StreamProvider<bool>((ref) async* {
  final service = ref.watch(connectivityServiceProvider);
  yield service.isOnline;
  yield* service.onlineStream;
});

final firebaseAuthProvider = Provider<FirebaseAuth>(
  (ref) => FirebaseAuth.instance,
);
final firestoreProvider = Provider<FirebaseFirestore>(
  (ref) => FirebaseFirestore.instance,
);
final firebaseMessagingProvider = Provider<FirebaseMessaging?>((ref) {
  try {
    return FirebaseMessaging.instance;
  } catch (_) {
    return null;
  }
});

final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  return FirebaseAuthRemoteDataSource(ref.watch(firebaseAuthProvider));
});

final stakeholdersRemoteDataSourceProvider =
    Provider<StakeholdersRemoteDataSource>((ref) {
      return FirestoreStakeholdersRemoteDataSource(
        ref.watch(firestoreProvider),
      );
    });

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    authRemote: ref.watch(authRemoteDataSourceProvider),
    stakeholdersRemote: ref.watch(stakeholdersRemoteDataSourceProvider),
  );
});

final inviteRemoteDataSourceProvider = Provider<InviteRemoteDataSource>((ref) {
  return FirestoreInviteRemoteDataSource(
    ref.watch(firestoreProvider),
    ref.watch(firebaseAuthProvider),
  );
});

final inviteRepositoryProvider = Provider<InviteRepository>((ref) {
  return InviteRepositoryImpl(ref.watch(inviteRemoteDataSourceProvider));
});

final resolveInviteLinkProvider = Provider((ref) {
  return ResolveInviteLink(ref.watch(inviteRepositoryProvider));
});

final acceptInviteProvider = Provider((ref) {
  return AcceptInvite(ref.watch(inviteRepositoryProvider));
});

final declineInviteProvider = Provider((ref) {
  return DeclineInvite(ref.watch(inviteRepositoryProvider));
});

final portalRepositoryProvider = Provider<PortalRepository>((ref) {
  return PortalRepositoryImpl(ref.watch(firestoreProvider));
});

final notificationsRepositoryProvider = Provider<NotificationsRepository>((
  ref,
) {
  final messaging = ref.watch(firebaseMessagingProvider);
  if (messaging == null) {
    return NoopNotificationsRepository();
  }
  return NotificationsRepositoryImpl(
    messaging: messaging,
    firestore: ref.watch(firestoreProvider),
  );
});

final signInWithGoogleProvider = Provider((ref) {
  return SignInWithGoogle(ref.watch(authRepositoryProvider));
});

final signOutProvider = Provider((ref) {
  return SignOut(ref.watch(authRepositoryProvider));
});
