import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/checklist.dart';
import '../models/checklist_item.dart';
import '../providers/checklist_provider.dart';
import '../providers/session_provider.dart';
import '../utils/app_spacing.dart';
import '../utils/app_text_styles.dart';
import '../widgets/item_tile.dart';
import '../widgets/primary_button.dart';
import '../widgets/state_message.dart';

class ForgotReportScreen extends StatefulWidget {
  const ForgotReportScreen({super.key});

  @override
  State<ForgotReportScreen> createState() => _ForgotReportScreenState();
}

class _ForgotReportScreenState extends State<ForgotReportScreen> {
  String? checklistId;
  final Set<String> forgottenIds = <String>{};
  String extraText = '';
  String? errorText;
  bool loadedChecklist = false;
  bool isSaving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (loadedChecklist) return;
    loadedChecklist = true;

    // Report on the checklist that was opened on the detail screen.
    final Object? opened = ModalRoute.of(context)?.settings.arguments;
    if (opened is Checklist) {
      checklistId = opened.id;
    }
  }

  void updateItem(String itemId) {
    setState(() {
      if (forgottenIds.contains(itemId)) {
        forgottenIds.remove(itemId);
      } else {
        forgottenIds.add(itemId);
      }
      if (errorText != null) {
        errorText = null;
      }
    });
  }

  Future<void> onSave(Checklist checklist) async {
    if (isSaving) return;

    int start = 0;
    while (start < extraText.length &&
        (extraText[start] == ' ' ||
            extraText[start] == '\t' ||
            extraText[start] == '\n' ||
            extraText[start] == '\r')) {
      start++;
    }
    int end = extraText.length;
    while (end > start &&
        (extraText[end - 1] == ' ' ||
            extraText[end - 1] == '\t' ||
            extraText[end - 1] == '\n' ||
            extraText[end - 1] == '\r')) {
      end--;
    }
    final String extraName = extraText.substring(start, end);

    if (forgottenIds.isEmpty && extraName.isEmpty) {
      setState(() {
        errorText = 'Select an item or type one';
      });
      return;
    }

    final List<String> forgottenItemIds = <String>[];
    final List<String> forgottenItemNames = <String>[];
    for (final ChecklistItem item in checklist.items) {
      if (forgottenIds.contains(item.id)) {
        forgottenItemIds.add(item.id);
        forgottenItemNames.add(item.name);
      }
    }

    setState(() {
      isSaving = true;
      errorText = null;
    });

    final SessionProvider sessionProvider = context.read<SessionProvider>();
    final String? errorMessage = await sessionProvider.reportForgotten(
      checklist: checklist,
      forgottenItemIds: forgottenItemIds,
      forgottenItemNames: forgottenItemNames,
      extraItemName: extraName,
    );

    if (!mounted) return;

    setState(() {
      isSaving = false;
    });

    if (errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errorMessage)),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Saved. Your list order is updated.')),
    );
    Navigator.pop(context);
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
    final Checklist? checklist;
    if (checklistId == null) {
      checklist = null;
    } else {
      checklist = checklistProvider.byId(checklistId!);
    }

    if (checklist == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(
            'What did you forget?',
            style: AppTextStyles.heading,
          ),
        ),
        body: missingChecklistBody(checklistProvider),
      );
    }

    final List<ChecklistItem> items = checklist.sortedItems;
    final String saveLabel;
    if (isSaving) {
      saveLabel = 'Saving...';
    } else {
      saveLabel = 'Save';
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'What did you forget?',
          style: AppTextStyles.heading,
        ),
      ),
      body: ListView(
        padding: AppSpacing.page,
        children: [
          Text(
            '${checklist.title} · last session',
            style: AppTextStyles.caption,
          ),
          const SizedBox(height: AppSpacing.md),
          if (items.isEmpty)
            Text(
              'No items in this checklist.',
              style: AppTextStyles.body,
            )
          else
            for (final ChecklistItem item in items)
              ItemTile(
                item: item,
                checked: forgottenIds.contains(item.id),
                onChanged: (bool? value) => updateItem(item.id),
              ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Something not on the list?',
            style: AppTextStyles.bodyBold,
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            enabled: !isSaving,
            onChanged: (String value) {
              extraText = value;
              if (errorText != null) {
                setState(() {
                  errorText = null;
                });
              }
            },
            decoration: InputDecoration(
              hintText: 'e.g. Umbrella',
              errorText: errorText,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            "Each forget raises the item's score for the next session.",
            style: AppTextStyles.caption,
          ),
          const SizedBox(height: AppSpacing.lg),
          PrimaryButton(
            label: saveLabel,
            onPressed: () {
              if (!isSaving) {
                onSave(checklist!);
              }
            },
          ),
        ],
      ),
    );
  }
}