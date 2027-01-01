import 'package:dev_hub_stakeholder_portal/app.dart';
import 'package:dev_hub_stakeholder_portal/core/di/providers.dart';
import 'package:dev_hub_stakeholder_portal/firebase_options.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();

  final useFirebase = const bool.fromEnvironment(
    'USE_FIREBASE',
    defaultValue: true,
  );

  if (!useFirebase) {
    runApp(
      const _StartupErrorApp(
        message:
            'Firebase is turned off for this run. Restart with Firebase config to use the portal.',
      ),
    );
    return;
  }

  if (DefaultFirebaseOptions.apiKey.startsWith('YOUR_FIREBASE')) {
    runApp(
      const _StartupErrorApp(
        message:
            'Firebase is not configured. Pass the Firebase --dart-define values and reload.',
      ),
    );
    return;
  }

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    if (kDebugMode) {
      debugPrint('Firebase init failed: $e');
    }
    runApp(const _StartupErrorApp());
    return;
  }

  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const DevHubStakeholderApp(),
    ),
  );
}

class _StartupErrorApp extends StatelessWidget {
  const _StartupErrorApp({
    this.message =
        'DevHub could not start. Refresh the page, or try again later.',
  });

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - 32,
                  ),
                  child: Center(
                    child: Text(message, textAlign: TextAlign.center),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
