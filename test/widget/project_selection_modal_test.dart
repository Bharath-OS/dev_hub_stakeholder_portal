import 'package:dev_hub_stakeholder_portal/features/projects/domain/entities/workspace_summary.dart';
import 'package:dev_hub_stakeholder_portal/features/projects/presentation/widgets/project_selection_modal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('modal lists multiple projects', (tester) async {
    String? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return ElevatedButton(
              onPressed: () => showProjectSelectionModal(
                context: context,
                workspaces: const [
                  WorkspaceSummary(
                    id: 'ws-1',
                    name: 'Alpha',
                    organizationName: 'acme',
                    avatarUrl: '',
                    teamCount: 2,
                  ),
                  WorkspaceSummary(
                    id: 'ws-2',
                    name: 'Beta',
                    organizationName: 'acme',
                    avatarUrl: '',
                    teamCount: 1,
                  ),
                ],
                onSelected: (id) => selected = id,
              ),
              child: const Text('open'),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(
      find.text('More than one project detected'),
      findsOneWidget,
    );

    await tester.tap(find.text('Beta'));
    await tester.pumpAndSettle();

    expect(selected, 'ws-2');
  });
}