import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/checklist.dart';
import '../models/dummy_data.dart';
import '../providers/checklist_provider.dart';
import '../providers/settings_provider.dart';
import '../routes.dart';
import '../utils/app_spacing.dart';
import '../widgets/checklist_card.dart';
import '../widgets/state_message.dart';
import '../widgets/weather_banner.dart';

/// First tab: the signed-in user's checklists from Firestore, as cards.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _openChecklist(BuildContext context, Checklist checklist) {
    Navigator.pushNamed(
      context,
      AppRoutes.checklistDetail,
      arguments: checklist,
    );
  }

  Future<void> _deleteChecklist(
    BuildContext context,
    Checklist checklist,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final checklists = context.read<ChecklistProvider>();
    final error = await checklists.delete(checklist.id);

    messenger.hideCurrentSnackBar();
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text('“${checklist.title}” deleted'),
        action: SnackBarAction(
          label: 'Undo',
          // Writes the checklist back with its old id, items and counts.
          onPressed: () async {
            final restoreError = await checklists.restore(checklist);
            messenger.showSnackBar(
              SnackBar(
                content: Text(restoreError ?? '“${checklist.title}” is back'),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ChecklistProvider>();
    final checklists = provider.checklists;
    final defaultCity = context.watch<SettingsProvider>().defaultCity;
    final weather = dummyWeather[defaultCity];

    // Today's tip for the default city chosen in Settings.
    final banner = weather == null ? null : WeatherBanner(weather: weather);

    final Widget? message;
    if (provider.isLoading) {
      message = const Center(child: CircularProgressIndicator());
    } else if (provider.error != null) {
      message = StateMessage.error(provider.error!, onRetry: provider.retry);
    } else if (checklists.isEmpty) {
      message = const StateMessage.empty(
        'No checklists yet',
        icon: Icons.checklist,
        details: 'Tap + to create your first checklist.',
      );
    } else {
      message = null;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Checklists'),
        automaticallyImplyLeading: false,
      ),
      body: message != null
          ? Column(
              children: [
                if (banner != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.sm,
                      AppSpacing.md,
                      0,
                    ),
                    child: banner,
                  ),
                Expanded(child: message),
              ],
            )
          : ListView(
              // Extra bottom space so the last card is not hidden by the button.
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.xl * 3,
              ),
              children: [
                if (banner != null) ...[
                  banner,
                  const SizedBox(height: AppSpacing.md),
                ],
                for (final checklist in checklists)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: ChecklistCard(
                      checklist: checklist,
                      onTap: () => _openChecklist(context, checklist),
                      onRemove: () => _deleteChecklist(context, checklist),
                    ),
                  ),
              ],
            ),
      // The + button lives in MainShell so it moves up when a SnackBar shows.
    );
  }
}
