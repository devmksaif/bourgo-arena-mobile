import 'dart:async';
import 'dart:developer' as developer;

import 'package:bourgo_arena_mobile/core/config/app_config.dart';
import 'package:bourgo_arena_mobile/core/di/locator.dart';

import 'package:bourgo_arena_mobile/core/utils/device_token_registrar.dart';
import 'package:bourgo_arena_mobile/core/theme/bourgo_theme.dart';
import 'package:bourgo_arena_mobile/presentation/auth/auth_state_notifier.dart';
import 'package:bourgo_arena_mobile/l10n/app_localizations.dart';
import 'package:bourgo_arena_mobile/presentation/settings/viewmodels/settings_view_model.dart';
import 'package:bourgo_arena_mobile/router.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

Future<void> main() async {
  runZonedGuarded(() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (AppConfig.hasInsecureProductionBaseUrl) {
    developer.log(
      'FATAL: insecure production BASE_URL "${AppConfig.baseUrl}". '
      'Build with --dart-define=BASE_URL=https://...',
      name: 'startup',
      level: 1200,
    );
    runApp(const _ErrorApp());
    return;
  }

  FlutterError.onError = (details) {
    developer.log(
      'Flutter error: ${details.exception}\n${details.stack}',
      name: 'flutter',
      level: 1200,
    );
    FlutterError.dumpErrorToConsole(details);
  };

  try {
    await Hive.initFlutter();
  } catch (e) {
    developer.log('Hive.initFlutter() failed: $e', name: 'startup');
    // Non-fatal: Hive is only used for API cache store. If init fails,
    // the DI layer will degrade to MemCacheStore.
  }

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    // Ignore Firebase init errors if options are missing
  }

  // Initialize Dependencies
  try {
    await initLocator();
  } catch (e, stack) {
    developer.log(
      'FATAL: initLocator() failed: $e\n$stack',
      name: 'startup',
      level: 1200,
    );
    runApp(const _ErrorApp());
    return;
  }


  unawaited(locator<DeviceTokenRegistrar>().registerIfPossible());

  runApp(
    BourgoArenaApp(
      settingsViewModel: locator<SettingsViewModel>(),
      authStateNotifier: locator<AuthStateNotifier>(),
    ),
  );
  }, (error, stack) {
    developer.log(
      'Unhandled zone error: $error\n$stack',
      name: 'runZonedGuarded',
      level: 1200,
    );
  });
}

/// The root widget of the Bourgo Arena application.
class BourgoArenaApp extends StatefulWidget {
  final SettingsViewModel settingsViewModel;
  final AuthStateNotifier authStateNotifier;

  /// Creates a [BourgoArenaApp].
  const BourgoArenaApp({
    super.key,
    required this.settingsViewModel,
    required this.authStateNotifier,
  });

  @override
  State<BourgoArenaApp> createState() => _BourgoArenaAppState();
}

class _BourgoArenaAppState extends State<BourgoArenaApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = createRouter(widget.settingsViewModel, widget.authStateNotifier);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.settingsViewModel,
      builder: (context, _) {
        return MaterialApp.router(
          title: 'Bourgo Arena',
          debugShowCheckedModeBanner: false,
          theme: BourgoTheme.lightTheme,
          darkTheme: BourgoTheme.darkTheme,
          themeMode: widget.settingsViewModel.themeMode,
          locale: widget.settingsViewModel.locale,
          routerConfig: _router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => child!,
        );
      },
    );
  }
}

/// Minimal error widget shown when the app fails to initialize.
class _ErrorApp extends StatelessWidget {
  const _ErrorApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Text(
                  'Unable to start the application.\nPlease try restarting.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
