import 'package:dev_hub_stakeholder_portal/core/error/failures.dart';
import 'package:fpdart/fpdart.dart';

enum NotificationSupport { supported, blocked, unsupported }

abstract class NotificationsRepository {
  NotificationSupport get support;

  Future<Either<Failure, bool>> isEnabled();

  Future<Either<Failure, bool>> requestPermissionAndRegister(String email);

  Future<Either<Failure, void>> unregisterToken(String email);

  Future<Either<Failure, void>> setEnabled(String email, bool enabled);
}