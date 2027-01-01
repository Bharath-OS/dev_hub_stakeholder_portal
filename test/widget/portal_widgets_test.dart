import 'package:dev_hub_stakeholder_portal/core/widgets/portal_widgets.dart';
import 'package:dev_hub_stakeholder_portal/features/portal/domain/entities/task_status.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _ResponsiveProbe extends StatelessWidget {
  const _ResponsiveProbe();

  @override
  Widget build(BuildContext context) {
    return Text('Mobile: ${ResponsiveLayout.isMobile(context)}');
  }
}

void main() {
  testWidgets('StatusChip renders label text', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: StatusChip(status: TaskWorkflowStatus.inReview),
        ),
      ),
    );

    expect(find.text('In Review'), findsOneWidget);
  });

  testWidgets('StateView renders retry action', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StateView(
            icon: Icons.error_outline,
            title: 'Error',
            message: 'Failed',
            actionLabel: 'Retry',
            onAction: () => tapped = true,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Retry'));
    expect(tapped, true);
  });

  testWidgets('PriorityChip renders an empty priority without crashing', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: PriorityChip(priority: '  ')),
      ),
    );

    expect(find.text('Medium'), findsOneWidget);
  });

  testWidgets('responsive layout fits at 360 width', (tester) async {
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(size: Size(360, 800)),
        child: MaterialApp(
          home: _ResponsiveProbe(),
        ),
      ),
    );
    expect(find.text('Mobile: true'), findsOneWidget);
  });
}