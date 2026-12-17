import 'package:dev_hub_stakeholder_portal/features/auth/data/models/stakeholder_model.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/entities/auth_user.dart';

abstract class StakeholdersRemoteDataSource {
  Future<StakeholderModel?> getByEmail(String email);

  Future<void> syncAfterLogin({
    required String email,
    required AuthUser user,
  });
}