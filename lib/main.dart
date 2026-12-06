import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import 'firebase_options.dart';
import 'providers/checklist_provider.dart';
import 'routes.dart';
import 'services/checklist_service.dart';
import 'utils/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const BeforeGoApp());
}

class BeforeGoApp extends StatelessWidget {
  const BeforeGoApp({super.key});

  /// App-wide state shared by several screens (signed-in user, checklists,
  /// sessions, settings, weather). Add your provider here when you push it,
  /// one line each, e.g.
  /// `ChangeNotifierProvider(create: (_) => AuthProvider(AuthService())),`
  /// Providers that depend on the signed-in user use
  /// `ChangeNotifierProxyProvider<AuthProvider, ...>`.
  static List<SingleChildWidget> get providers => [
        // Gets the signed-in user's uid through setUser. When AuthProvider is
        // added this becomes ChangeNotifierProxyProvider<AuthProvider,
        // ChecklistProvider> with update: (_, auth, p) => p!..setUser(auth.user?.id).
        ChangeNotifierProvider(
          create: (_) => ChecklistProvider(ChecklistService()),
        ),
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
