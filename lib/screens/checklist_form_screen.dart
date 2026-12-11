import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/checklist.dart';
import '../models/checklist_icons.dart';
import '../models/checklist_item.dart';
import '../models/dummy_data.dart';
import '../providers/checklist_provider.dart';
import '../routes.dart';
import '../utils/app_colors.dart';
import '../utils/app_spacing.dart';
import '../utils/app_text_styles.dart';
import '../widgets/app_text_field.dart';
import '../widgets/city_dropdown.dart';
import '../widgets/primary_button.dart';

class ChecklistFormScreen extends StatefulWidget {
  const ChecklistFormScreen({super.key});

  @override
  State<ChecklistFormScreen> createState() => _ChecklistFormScreenState();
}

class _ChecklistFormScreenState extends State<ChecklistFormScreen> {
  String _iconName = ChecklistIcons.names.first;
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _itemController = TextEditingController();
  final List<ChecklistItem> _items = [];
  bool _showItemsError = false;
  Checklist? _checklist;
  String _city = defaultCity;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;

    _checklist = ModalRoute.of(context)?.settings.arguments as Checklist?;
    if (_checklist != null) {
      _nameController.text = _checklist!.title;
      _city = _checklist!.city;
      _iconName = _checklist!.iconName;
      _items.addAll(_checklist!.items);
    }

    // The checklist's city may have been removed in Settings since it was made.
    if (!savedCities.contains(_city)) _city = defaultCity;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _itemController.dispose();
    super.dispose();
  }

  void _addItem() {
    final name = _itemController.text.trim();
    if (name.isEmpty) return;

    setState(() {
      _items.add(ChecklistItem(
        id: '${DateTime.now().microsecondsSinceEpoch}',
        name: name,
      ));
      _itemController.clear();
      _showItemsError = false;
    });
  }

  Future<void> _save() async {
    final formOk = _formKey.currentState!.validate();
    setState(() => _showItemsError = _items.isEmpty);
    if (!formOk || _items.isEmpty) return;

    final name = _nameController.text.trim();
    final provider = context.read<ChecklistProvider>();
    final error = _checklist == null
        ? await provider.add(_newChecklist(name))
        : await provider.update(_checklist!.copyWith(
            title: name,
            city: _city,
            iconName: _iconName,
            items: List.of(_items),
          ));
    if (!mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
      return;
    }

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Checklist saved'),
        content: Text(
          '"$name" was ${_checklist == null ? 'added' : 'updated'} '
          'with ${_items.length} items.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pushNamedAndRemoveUntil(
              dialogContext,
              AppRoutes.home,
              (route) => false,
            ),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Checklist _newChecklist(String name) {
    return Checklist(
      id: '',
      title: name,
      city: _city,
      iconName: _iconName,
      items: List.of(_items),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_checklist == null ? 'New Checklist' : 'Edit Checklist'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: AppSpacing.page,
          children: [
            AppTextField(
              label: 'Checklist name',
              controller: _nameController,
              validator: FieldValidators.required('Please enter a name'),
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: AppSpacing.md),
            CityDropdown(
              value: _city,
              onChanged: (city) => setState(() => _city = city),
            ),
            const SizedBox(height: AppSpacing.lg),
            const Text('ICON', style: AppTextStyles.label),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final name in ChecklistIcons.names) _iconButton(name),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            const Text('ITEMS', style: AppTextStyles.label),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    label: 'Add item',
                    controller: _itemController,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _addItem(),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                IconButton.filled(
                  onPressed: _addItem,
                  icon: const Icon(Icons.add),
                  tooltip: 'Add item',
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (var i = 0; i < _items.length; i++)
                  Chip(
                    label: Text(_items[i].name),
                    onDeleted: () => setState(() => _items.removeAt(i)),
                  ),
              ],
            ),
            if (_showItemsError)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Text(
                  'Add at least one item',
                  style: AppTextStyles.caption.copyWith(color: AppColors.error),
                ),
              ),
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(label: 'Save', onPressed: _save),
          ],
        ),
      ),
    );
  }

  Widget _iconButton(String name) {
    final selected = name == _iconName;

    return InkWell(
      onTap: () => setState(() => _iconName = name),
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryLight : AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Icon(
          ChecklistIcons.iconFor(name),
          color: selected ? AppColors.primary : AppColors.textMuted,
        ),
      ),
    );
  }
}
