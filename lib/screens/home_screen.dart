import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/checklist.dart';
import '../models/dummy_data.dart';
import '../providers/checklist_provider.dart';
import '../routes.dart';
import '../utils/app_colors.dart';
import '../utils/app_spacing.dart';
import '../utils/app_text_styles.dart';
import '../widgets/checklist_card.dart';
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
    final error = await context.read<ChecklistProvider>().delete(checklist.id);

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(error ?? '“${checklist.title}” deleted')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final checklists = context.watch<ChecklistProvider>().checklists;
    final weather = dummyWeather[defaultCity];

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Checklists'),
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        // Extra bottom space so the last card is not hidden by the button.
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.xl * 3,
        ),
        children: [
          // Today's tip for the default city chosen in Settings.
          if (weather != null) ...[
            WeatherBanner(weather: weather),
            const SizedBox(height: AppSpacing.md),
          ],
          if (checklists.isEmpty)
            const _EmptyState()
          else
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

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
      child: Column(
        children: [
          Icon(Icons.checklist, size: 56, color: AppColors.textMuted),
          SizedBox(height: AppSpacing.sm),
          Text('No checklists yet', style: AppTextStyles.heading),
          SizedBox(height: AppSpacing.xs),
          Text(
            'Tap + to create your first checklist.',
            style: AppTextStyles.caption,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
