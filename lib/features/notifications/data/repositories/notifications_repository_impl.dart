import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dev_hub_stakeholder_portal/core/error/failures.dart';
import 'package:dev_hub_stakeholder_portal/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:fpdart/fpdart.dart';
import 'package:flutter/foundation.dart';

class NotificationsRepositoryImpl implements NotificationsRepository {
  NotificationsRepositoryImpl({
    this._messaging,
    this._firestore,
    String? vapidKey,
  }) : _vapidKey = vapidKey ??
            const String.fromEnvironment('FIREBASE_VAPID_KEY', defaultValue: '');

  final FirebaseMessaging? _messaging;
  final FirebaseFirestore? _firestore;
  final String _vapidKey;

  @override
  NotificationSupport get support {
    if (kIsWeb == false) return NotificationSupport.unsupported;
    if (_messaging == null) return NotificationSupport.unsupported;
    return NotificationSupport.supported;
  }

  @override
  Future<Either<Failure, bool>> isEnabled() async {
    if (_messaging == null) return right(false);
    try {
      final settings = await _messaging.getNotificationSettings();
      return right(
        settings.authorizationStatus == AuthorizationStatus.authorized,
      );
    } catch (_) {
      return right(false);
    }
  }

  @override
  Future<Either<Failure, bool>> requestPermissionAndRegister(
    String email,
  ) async {
    if (_messaging == null || _firestore == null) {
      return left(const ServerFailure('Push notifications are not supported.'));
    }
    try {
      final settings = await _messaging.requestPermission();
      if (settings.authorizationStatus != AuthorizationStatus.authorized) {
        return right(false);
      }

      if (_vapidKey.isEmpty) {
        return left(
          const ValidationFailure(
            'VAPID key is missing. Set FIREBASE_VAPID_KEY via --dart-define.',
          ),
        );
      }

      final token = await _messaging.getToken(vapidKey: _vapidKey);
      if (token == null || token.isEmpty) {
        return right(false);
      }

      await _writeToken(email, token, enabled: true);
      return right(true);
    } catch (e) {
      return left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> unregisterToken(String email) async {
    if (_messaging == null || _firestore == null) {
      return right(null);
    }
    try {
      final token = await _messaging.getToken(vapidKey: _vapidKey);
      if (token != null) {
        await _writeToken(email, token, enabled: false);
      }
      return right(null);
    } catch (e) {
      return left(ServerFailure(e.toString()));
    }
  }

  Future<void> _writeToken(
    String email,
    String token, {
    required bool enabled,
  }) async {
    final firestore = _firestore;
    if (firestore == null) return;
    final normalized = email.trim().toLowerCase();
    final invites = await firestore
        .collectionGroup('Stakeholders')
        .where('email', isEqualTo: normalized)
        .where('status', isEqualTo: 'accepted')
        .get();

    for (final doc in invites.docs) {
      await doc.reference.set(
        {
          'fcmTokens': enabled
              ? FieldValue.arrayUnion([token])
              : FieldValue.arrayRemove([token]),
          'notificationsEnabled': enabled,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    }
  }

  @override
  Future<Either<Failure, void>> setEnabled(String email, bool enabled) async {
    if (!enabled) {
      return unregisterToken(email);
    }
    final result = await requestPermissionAndRegister(email);
    return result.fold(left, (enabled) {
      if (enabled) return right(null);
      return left(
        const ValidationFailure(
          'Notifications were not enabled. Allow notifications in this browser and try again.',
        ),
      );
    });
  }
}

class NoopNotificationsRepository implements NotificationsRepository {
  @override
  NotificationSupport get support => NotificationSupport.unsupported;

  @override
  Future<Either<Failure, bool>> isEnabled() async => right(false);

  @override
  Future<Either<Failure, bool>> requestPermissionAndRegister(String email) async =>
      right(false);

  @override
  Future<Either<Failure, void>> setEnabled(String email, bool enabled) async =>
      right(null);

  @override
  Future<Either<Failure, void>> unregisterToken(String email) async =>
      right(null);
}