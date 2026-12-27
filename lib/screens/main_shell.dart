import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/settings_provider.dart';
import '../routes.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/offline_banner.dart';
import 'home_screen.dart';
import 'settings_screen.dart';
import 'statistics_screen.dart';

/// Holds the three tabs (Home, Statistics, Settings) and the bottom bar. The
/// open tab is kept in SettingsProvider, so the app reopens on the same one.
class MainShell extends StatelessWidget {
  const MainShell({super.key});

  @override
  Widget build(BuildContext context) {
    final currentIndex = context.watch<SettingsProvider>().lastTab;

    return Scaffold(
      // IndexedStack keeps each tab's state when switching tabs. The tabs are
      // not const so they rebuild on every switch, e.g. Home shows the new
      // default city right after it is changed in Settings.
      body: IndexedStack(
        index: currentIndex,
        children: [
          HomeScreen(),
          StatisticsScreen(),
          SettingsScreen(),
        ],
      ),
      // Kept here rather than in HomeScreen: SnackBars are shown in this outer
      // Scaffold, and only its own button slides up out of their way.
      floatingActionButton: currentIndex == 0
          ? FloatingActionButton(
              onPressed: () =>
                  Navigator.pushNamed(context, AppRoutes.checklistForm),
              tooltip: 'New checklist',
              child: const Icon(Icons.add),
            )
          : null,
      // The banner sits on top of the bottom bar, so it is visible on every
      // tab and the button and SnackBars stay above it.
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const OfflineBanner(),
          AppBottomNav(
            currentIndex: currentIndex,
            onTap: context.read<SettingsProvider>().setLastTab,
          ),
        ],
      ),
    );
  }
}
