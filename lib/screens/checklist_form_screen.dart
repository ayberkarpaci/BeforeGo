import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/checklist.dart';
import '../models/checklist_icons.dart';
import '../models/checklist_item.dart';
import '../providers/checklist_provider.dart';
import '../providers/settings_provider.dart';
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
  static const int _maxLength = 40;

  String _iconName = ChecklistIcons.names.first;
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _itemController = TextEditingController();
  final List<ChecklistItem> _items = [];
  bool _showItemsError = false;
  bool _saving = false;
  Checklist? _checklist;
  String _city = '';
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;

    final settings = context.read<SettingsProvider>();
    _city = settings.defaultCity;

    _checklist = ModalRoute.of(context)?.settings.arguments as Checklist?;
    if (_checklist != null) {
      _nameController.text = _checklist!.title;
      _city = _checklist!.city;
      _iconName = _checklist!.iconName;
      _items.addAll(_checklist!.items);
    }

    // The checklist's city may have been removed in Settings since it was made.
    if (!settings.cities.contains(_city)) _city = settings.defaultCity;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _itemController.dispose();
    super.dispose();
  }

  String? _validateName(String? value) {
    final name = (value ?? '').trim();
    if (name.isEmpty) return 'Please enter a name';
    if (name.length > _maxLength) return 'Use at most $_maxLength characters';
    return null;
  }

  bool _hasItem(String name) {
    return _items.any((item) => item.name.toLowerCase() == name.toLowerCase());
  }

  String? _validateItem(String? value) {
    final name = (value ?? '').trim();
    if (name.length > _maxLength) return 'Use at most $_maxLength characters';
    if (name.isNotEmpty && _hasItem(name)) {
      return 'This item is already on the list';
    }
    return null;
  }

  void _addItem() {
    final name = _itemController.text.trim();
    if (name.isEmpty || _validateItem(name) != null) return;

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
    _addItem();
    final formOk = _formKey.currentState!.validate();
    setState(() => _showItemsError = _items.isEmpty);
    if (!formOk || _items.isEmpty) return;

    final name = _nameController.text.trim();
    final provider = context.read<ChecklistProvider>();
    setState(() => _saving = true);
    final error = _checklist == null
        ? await provider.add(_newChecklist(name))
        : await provider.update(_checklist!.copyWith(
            title: name,
            city: _city,
            iconName: _iconName,
            items: List.of(_items),
          ));
    if (!mounted) return;
    setState(() => _saving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error ?? 'Checklist saved')),
    );
    if (error == null) {
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.home,
        (route) => false,
      );
    }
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
              validator: _validateName,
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
                    validator: _validateItem,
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
            PrimaryButton(
              label: 'Save',
              onPressed: _save,
              isLoading: _saving,
            ),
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
