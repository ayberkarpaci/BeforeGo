import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async';

import '../models/checklist.dart';
import '../models/checklist_item.dart';
import '../providers/checklist_provider.dart';
import '../providers/session_provider.dart';
import '../routes.dart';
import '../utils/app_colors.dart';
import '../utils/app_spacing.dart';
import '../utils/app_text_styles.dart';
import '../widgets/item_tile.dart';
import '../widgets/primary_button.dart';
import '../widgets/state_message.dart';
import '../widgets/weather_banner.dart';
import '../providers/auth_provider.dart';
import '../services/packing_progress_service.dart';


class PackingScreen extends StatefulWidget {
  const PackingScreen({super.key});

  @override
  State<PackingScreen> createState() => _PackingScreenState();
}

class _PackingScreenState extends State<PackingScreen> {
  String? checklistId;
  String? userId;
  late final PackingProgressService progressService;
  final List<ChecklistItem> extraItems = <ChecklistItem>[];
  final Set<String> checkedIds = <String>{};
  bool loadedChecklist = false;
  bool isSaving = false;
  bool isFinished = false;

  @override
void didChangeDependencies() {
  super.didChangeDependencies();
  if (loadedChecklist) return;
  loadedChecklist = true;

  progressService = context.read<PackingProgressService>();
  userId = context.read<AuthProvider>().user?.id;

  // Show the checklist that was opened on the detail screen.
  final Object? opened = ModalRoute.of(context)?.settings.arguments;
  if (opened is Checklist) {
    checklistId = opened.id;
    final String? uid = userId;
    if (uid != null && uid.isNotEmpty) {
      unawaited(loadProgress(uid, opened.id));
    }
  }
}

Future<void> loadProgress(String uid, String id) async {
  final PackingProgress? saved = await progressService.load(uid, id);
  if (!mounted || saved == null || isFinished) return;

  setState(() {
    checkedIds.addAll(saved.checkedIds);
    for (final ChecklistItem extra in saved.extraItems) {
      final bool exists =
          extraItems.any((ChecklistItem item) => item.id == extra.id);
      if (!exists) {
        extraItems.add(extra);
      }
    }
  });
}

void saveProgress() {
  final String? uid = userId;
  final String? id = checklistId;
  if (uid == null || uid.isEmpty || id == null || isFinished) return;

  if (checkedIds.isEmpty && extraItems.isEmpty) {
    unawaited(progressService.delete(uid, id));
    return;
  }

  unawaited(
    progressService.save(
      uid,
      id,
      PackingProgress(
        checkedIds: Set<String>.from(checkedIds),
        extraItems: List<ChecklistItem>.from(extraItems),
      ),
    ),
  );
}

  Future<void> finishPacking(Checklist checklist) async {
    if (isSaving) return;
    setState(() {
      isSaving = true;
    });

    final SessionProvider sessionProvider = context.read<SessionProvider>();
    final List<ChecklistItem>? itemsToScore =
        sessionProvider.isLoading || sessionProvider.error != null
            ? null
            : checklist.items;
    final String? errorMessage = await sessionProvider.finishPacking(
      checklist.id,
      checklist.title,
      items: itemsToScore,
    );

    if (!mounted) return;

    if (errorMessage != null) {
    setState(() {
      isSaving = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(errorMessage)),
    );
    return;
  }

  isFinished = true;
  final String? uid = userId;
  if (uid != null && uid.isNotEmpty) {
    await progressService.delete(uid, checklist.id);
  }

  if (!mounted) return;

  setState(() {
    isSaving = false;
  });

  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('Have a good trip!')),
  );
  Navigator.pushNamedAndRemoveUntil(context, AppRoutes.home, (route) => false);
  }

  void updateItem(String itemId) {
    setState(() {
      if (checkedIds.contains(itemId)) {
        checkedIds.remove(itemId);
      } 
      else {
        checkedIds.add(itemId);
      }
    });
    saveProgress();
  }

  void addSuggestedItem(String itemName, List<ChecklistItem> currentItems) {
    for (final ChecklistItem item in currentItems) {
      if (item.name == itemName) {
        return;
      }
    }

    setState(() {
      extraItems.add(
        ChecklistItem(
          id: 'weather_$itemName',
          name: itemName,
        ),
      );
    });
    saveProgress();
  }

  /// Shown while the checklists load, when loading fails, or when the
  /// checklist was deleted.
  Widget missingChecklistBody(ChecklistProvider provider) {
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

  @override
  Widget build(BuildContext context) {
    final ChecklistProvider checklistProvider =
        context.watch<ChecklistProvider>();
    final Checklist? checklist =
        checklistId == null ? null : checklistProvider.byId(checklistId!);

    if (checklist == null) {
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text('Packing', style: AppTextStyles.heading),
        ),
        body: missingChecklistBody(checklistProvider),
      );
    }

    final List<ChecklistItem> items = <ChecklistItem>[];
    for (final ChecklistItem item in checklist.sortedItems) {
      items.add(item);
    }
    for (final ChecklistItem extra in extraItems) {
      bool alreadyExists = false;
      for (final ChecklistItem existing in items) {
        if (existing.name == extra.name) {
          alreadyExists = true;
          break;
        }
      }
      if (!alreadyExists) {
        items.add(extra);
      }
    }

    final int totalCount = items.length;
    int readyCount = 0;
    for (final ChecklistItem item in items) {
      if (checkedIds.contains(item.id)) {
        readyCount++;
      }
    }
    final double progress;
    if (totalCount == 0){
      progress = 0;
    } else{
      progress = readyCount / totalCount;
    }
    

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Packing · ${checklist.title}',
          style: AppTextStyles.heading,
        ),
      ),
      body: ListView(
        padding: AppSpacing.page,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '$readyCount of $totalCount ready',
                  style: AppTextStyles.bodyBold,
                ),
              ),
              Text(
                '${(progress * 100).round()}%',
                style: AppTextStyles.caption,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            height: AppSpacing.sm,
            color: AppColors.primaryLight,
            child: Row(
              children: [
                if (readyCount > 0)
                  Expanded(
                    flex: readyCount,
                    child: Container(color: AppColors.primary),
                  ),
                if (totalCount - readyCount > 0)
                  Expanded(
                    flex: totalCount - readyCount,
                    child: const SizedBox(),
                  ),
              ],
            ),
          ),
          if (checklist.city.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            CityWeatherBanner(
              city: checklist.city,
              onAddItem: (String itemName) => addSuggestedItem(itemName, items),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Text(
            'ITEMS TO PACK',
            style: AppTextStyles.label,
          ),
          const SizedBox(height: AppSpacing.sm),
          if (items.isEmpty)
            Text(
              'No items in this checklist.',
              style: AppTextStyles.body,
            )
          else
            for (final ChecklistItem item in items)
              ItemTile(
                item: item,
                showScore: false,
                checked: checkedIds.contains(item.id),
                onChanged: (bool? value) => updateItem(item.id),
              ),
          const SizedBox(height: AppSpacing.md),
          PrimaryButton(
            label: isSaving ? 'Saving...' : "I'm ready",
            onPressed: () {
              if (!isSaving) {
                finishPacking(checklist);
              }
            },
          ),
        ],
      ),
    );
  }
}