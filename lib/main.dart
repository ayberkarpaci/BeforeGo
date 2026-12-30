import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/checklist_provider.dart';
import 'providers/connectivity_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/weather_provider.dart';
import 'routes.dart';
import 'services/auth_service.dart';
import 'services/checklist_service.dart';
import 'services/connectivity_service.dart';
import 'services/draft_service.dart';
import 'services/settings_service.dart';
import 'services/weather_cache_service.dart';
import 'services/weather_service.dart';
import 'utils/app_theme.dart';
import 'providers/session_provider.dart';
import 'services/session_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const BeforeGoApp());
}

class BeforeGoApp extends StatelessWidget {
  const BeforeGoApp({
    super.key,
    this.authService,
    this.checklistService,
    this.settingsService,
    this.weatherService,
    this.sessionService,
    this.connectivityService,
    this.weatherCacheService,
    this.draftService,
  });

  /// Tests pass fake services here so the app runs without Firebase.
  final AuthService? authService;
  final ChecklistService? checklistService;
  final SettingsService? settingsService;
  final WeatherService? weatherService;
  final ConnectivityService? connectivityService;
  final WeatherCacheService? weatherCacheService;
  final SessionService? sessionService;
  final DraftService? draftService;

  /// App-wide state shared by several screens (signed-in user, checklists,
  /// sessions, settings, weather). Add your provider here when you push it,
  /// one line each, e.g.
  /// `ChangeNotifierProvider(create: (_) => AuthProvider(AuthService())),`
  /// Providers that depend on the signed-in user use
  /// `ChangeNotifierProxyProvider<AuthProvider, ...>`.
  List<SingleChildWidget> get providers => [
    ChangeNotifierProvider(
      create: (_) => AuthProvider(authService ?? AuthService()),
    ),
    // Gets the signed-in user's uid through setUser, so it reloads after
    // log in and clears after log out.
    ChangeNotifierProxyProvider<AuthProvider, ChecklistProvider>(
      create: (_) => ChecklistProvider(checklistService ?? ChecklistService()),
      update: (_, auth, checklists) => checklists!..setUser(auth.user?.id),
    ),
    ChangeNotifierProxyProvider<AuthProvider, SessionProvider>(
      create: (_) => SessionProvider(sessionService ?? SessionService()),
      update: (_, auth, sessions) => sessions!..setUser(auth.user?.id),
    ),
    // The user's saved cities and default city from Shared Preferences.
    ChangeNotifierProxyProvider<AuthProvider, SettingsProvider>(
      create: (_) => SettingsProvider(settingsService ?? SettingsService()),
      update: (_, auth, settings) => settings!..setUser(auth.user?.id),
    ),
    // Today's forecast per city from Open-Meteo, for Home and Packing.
    ChangeNotifierProvider(
      create: (_) => WeatherProvider(
        weatherService ?? WeatherService(),
        cache: weatherCacheService,
      ),
    ),
    // Whether the phone is offline, for the offline banner.
    ChangeNotifierProvider(
      create: (_) =>
          ConnectivityProvider(connectivityService ?? ConnectivityService()),
    ),
    Provider(create: (_) => draftService ?? DraftService()),
  ];

  @override
  Widget build(BuildContext context) {
    final app = MaterialApp(
      title: 'BeforeGo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: AppRoutes.welcome,
      routes: AppRoutes.routes,
    );

    // MultiProvider needs at least one provider, so the app is wrapped
    // once the first one is added.
    if (providers.isEmpty) return app;
    return MultiProvider(providers: providers, child: app);
  }
}
