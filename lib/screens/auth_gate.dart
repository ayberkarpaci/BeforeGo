import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import 'main_shell.dart';
import 'welcome_screen.dart';

/// The first screen. Firebase keeps the session on the device, so a user
/// who reopens the app goes straight to Home without logging in again.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (auth.isCheckingSession) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (auth.user != null) return const MainShell();
    return const WelcomeScreen();
  }
}
