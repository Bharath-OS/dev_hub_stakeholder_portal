import 'package:dev_hub_stakeholder_portal/core/di/providers.dart';
import 'package:dev_hub_stakeholder_portal/core/error/failures.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/repositories/portal_repository.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/presentation/providers/portal_notifier.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

import '../../../fakes/fake_repositories.dart';

void main() {
  test('failed reload keeps the last report for the same project', () async {
    final repository = _FlakyPortalRepository();
    final container = ProviderContainer(
      overrides: [portalRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);

    final notifier = container.read(portalNotifierProvider.notifier);
    await notifier.loadPortal('ws-1');
    expect(container.read(portalNotifierProvider).data?.workspace.name, 'Acme Portal');

    repository.failNext = true;
    await notifier.loadPortal('ws-1');

    final state = container.read(portalNotifierProvider);
    expect(state.data?.workspace.name, 'Acme Portal');
    expect(state.failureMessage, isNotNull);
  });
}

class _FlakyPortalRepository extends FakePortalRepository {
  _FlakyPortalRepository() : super(portalData: samplePortalData());

  bool failNext = false;

  @override
  Future<Either<Failure, PortalData>> loadPortal(String workspaceId) async {
    if (failNext) {
      return left(const ServerFailure('temporary failure'));
    }
    return super.loadPortal(workspaceId);
  }
}
