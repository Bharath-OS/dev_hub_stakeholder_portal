import 'package:dev_hub_stakeholder_portal/core/constants/app_colors.dart';
import 'package:dev_hub_stakeholder_portal/core/constants/app_text_styles.dart';
import 'package:dev_hub_stakeholder_portal/core/widgets/portal_widgets.dart';
import 'package:material_ui/material_ui.dart';

class RouteUnavailableScreen extends StatelessWidget {
  const RouteUnavailableScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final padding = ResponsiveLayout.pagePadding(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: EdgeInsets.all(padding),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - padding * 2,
                ),
                child: Center(
                  child: Text(
                    'This page is unavailable',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.heading,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
