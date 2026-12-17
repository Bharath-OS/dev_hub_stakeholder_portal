import 'package:dev_hub_stakeholder_portal/core/error/failures.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/data/models/stakeholder_model.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/entities/auth_user.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/domain/usecases/verify_stakeholder.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../fakes/fake_repositories.dart';

void main() {
  late FakeAuthRepository repository;
  late VerifyStakeholder useCase;

  setUp(() {
    repository = FakeAuthRepository(stakeholder: sampleStakeholder());
    useCase = VerifyStakeholder(repository);
  });

  const user = AuthUser(
    uid: 'u1',
    email: 'Client@Example.com',
    displayName: 'Client',
    photoUrl: '',
    emailVerified: true,
  );

  test('rejects unverified email', () async {
    final result = await useCase(
      const AuthUser(
        uid: 'u1',
        email: 'a@b.com',
        displayName: 'A',
        photoUrl: '',
        emailVerified: false,
      ),
    );
    expect(result.isLeft(), true);
    result.fold((l) => expect(l, isA<UnauthorizedFailure>()), (_) => fail(''));
  });

  test('returns unauthorized when stakeholder inactive', () async {
    repository.stakeholder = const StakeholderModel(
      email: 'client@example.com',
      displayName: 'Client',
      photoUrl: '',
      workspaceIds: ['ws-1'],
      active: false,
      notificationsEnabled: true,
    );
    final result = await useCase(user);
    expect(result.isLeft(), true);
  });

  test('returns failure when stakeholder missing', () async {
    repository.stakeholder = null;
    final result = await useCase(user);
    expect(result.isLeft(), true);
  });

  test('accepts active stakeholder', () async {
    final result = await useCase(user);
    expect(result.isRight(), true);
  });

  test('rejects empty workspace list', () async {
    repository.stakeholder = const StakeholderModel(
      email: 'client@example.com',
      displayName: 'Client',
      photoUrl: '',
      workspaceIds: [],
      active: true,
      notificationsEnabled: true,
    );
    final result = await useCase(user);
    expect(result.isLeft(), true);
  });
}