import 'package:dev_hub_stakeholder_portal/core/constants/theme.dart';
import 'package:dev_hub_stakeholder_portal/core/router/app_router.dart';
import 'package:dev_hub_stakeholder_portal/features/auth/presentation/providers/session_notifier.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class DevHubStakeholderApp extends ConsumerStatefulWidget {
  const DevHubStakeholderApp({super.key});

  @override
  ConsumerState<DevHubStakeholderApp> createState() =>
      _DevHubStakeholderAppState();
}

class _DevHubStakeholderAppState extends ConsumerState<DevHubStakeholderApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await ref.read(sessionNotifierProvider.notifier).bootstrap();
      } catch (error) {
        debugPrint('Session bootstrap failed: $error');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(goRouterProvider);
    return MaterialApp.router(
      title: 'DevHub Stakeholder Portal',
      theme: AppTheme.appTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.light,
      routerConfig: router,
    );
  }
}