import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/checklist.dart';
import '../providers/checklist_provider.dart';
import '../routes.dart';
import '../utils/app_colors.dart';
import '../utils/app_date_utils.dart';
import '../utils/app_spacing.dart';
import '../utils/app_text_styles.dart';
import '../widgets/item_tile.dart';
import '../widgets/primary_button.dart';
import '../widgets/secondary_button.dart';
import '../widgets/state_message.dart';

class ChecklistDetailScreen extends StatelessWidget {
  const ChecklistDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final argument = ModalRoute.of(context)?.settings.arguments as Checklist?;
    final provider = context.watch<ChecklistProvider>();
    final checklist = argument == null ? null : provider.byId(argument.id);

    if (checklist == null) {
      return Scaffold(
        appBar: AppBar(title: Text(argument?.title ?? 'Checklist')),
        body: _emptyBody(provider),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(checklist.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pushNamed(
              context,
              AppRoutes.checklistForm,
              arguments: checklist,
            ),
            child: const Text('Edit'),
          ),
        ],
      ),
      body: ListView(
        padding: AppSpacing.page,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            child: Image.network(
              checklist.coverImageUrl,
              height: 140,
              width: double.infinity,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, progress) =>
                  progress == null ? child : _coverFallback(checklist),
              errorBuilder: (context, error, stackTrace) =>
                  _coverFallback(checklist),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Weather city: ${checklist.city} · ${_lastPackedText(checklist)}',
            style: AppTextStyles.caption,
          ),
          const SizedBox(height: AppSpacing.md),
          const Text('ITEMS, SORTED BY SCORE', style: AppTextStyles.label),
          const SizedBox(height: AppSpacing.sm),
          for (final item in checklist.sortedItems) ItemTile(item: item),
          const SizedBox(height: AppSpacing.md),
          PrimaryButton(
            label: 'Start packing',
            onPressed: () => Navigator.pushNamed(
              context,
              AppRoutes.packing,
              arguments: checklist,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SecondaryButton(
            label: 'Forgot something last time?',
            onPressed: () => Navigator.pushNamed(
              context,
              AppRoutes.forgotReport,
              arguments: checklist,
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyBody(ChecklistProvider provider) {
    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.error != null) {
      return StateMessage.error(provider.error!, onRetry: provider.retry);
    }
    return const StateMessage.empty(
      'This checklist no longer exists',
      icon: Icons.search_off,
    );
  }

  Widget _coverFallback(Checklist checklist) {
    return Container(
      height: 140,
      color: AppColors.primaryLight,
      alignment: Alignment.center,
      child: Icon(checklist.icon, color: AppColors.primary, size: 48),
    );
  }

  String _lastPackedText(Checklist checklist) {
    if (checklist.lastPacked == null) return 'not packed yet';
    return 'last packed ${AppDateUtils.shortDate(checklist.lastPacked!)}';
  }
}
