import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/checklist.dart';
import '../models/checklist_colors.dart';
import '../models/checklist_icons.dart';
import '../models/checklist_item.dart';
import '../providers/auth_provider.dart';
import '../providers/checklist_provider.dart';
import '../providers/settings_provider.dart';
import '../routes.dart';
import '../services/draft_service.dart';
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
  String _colorName = ChecklistColors.names.first;
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _itemController = TextEditingController();
  final List<ChecklistItem> _items = [];
  bool _showItemsError = false;
  bool _saving = false;
  Checklist? _checklist;
  String _city = '';
  bool _loaded = false;
  String? _uid;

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
      _colorName = _checklist!.colorName;
      _items.addAll(_checklist!.items);
    }

    // The checklist's city may have been removed in Settings since it was made.
    if (!settings.cities.contains(_city)) _city = settings.defaultCity;

    _uid = context.read<AuthProvider>().user?.id;
    if (_checklist == null) _loadDraft();
  }

  Future<void> _loadDraft() async {
    final uid = _uid;
    if (uid == null) return;
    final draft = await context.read<DraftService>().load(uid);
    if (!mounted) return;

    if (draft != null) {
      final cities = context.read<SettingsProvider>().cities;
      setState(() {
        _nameController.text = draft.title;
        if (cities.contains(draft.city)) _city = draft.city;
        _iconName = draft.iconName;
        _colorName = draft.colorName;
        _items.addAll(draft.items);
      });
    }
    _nameController.addListener(_saveDraft);
  }

  void _saveDraft() {
    final uid = _uid;
    if (uid == null || _checklist != null) return;

    final drafts = context.read<DraftService>();
    if (_nameController.text.trim().isEmpty && _items.isEmpty) {
      drafts.delete(uid);
    } else {
      drafts.save(uid, _newChecklist(_nameController.text));
    }
  }

  void _change(VoidCallback change) {
    setState(change);
    _saveDraft();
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

  bool _hasItem(String name, {ChecklistItem? except}) {
    return _items.any((item) =>
        item != except && item.name.toLowerCase() == name.toLowerCase());
  }

  String? _validateItem(String? value, {ChecklistItem? except}) {
    final name = (value ?? '').trim();
    if (name.length > _maxLength) return 'Use at most $_maxLength characters';
    if (name.isNotEmpty && _hasItem(name, except: except)) {
      return 'This item is already on the list';
    }
    return null;
  }

  void _addItem() {
    final name = _itemController.text.trim();
    if (name.isEmpty || _validateItem(name) != null) return;

    _change(() {
      _items.add(ChecklistItem(
        id: '${DateTime.now().microsecondsSinceEpoch}',
        name: name,
      ));
      _itemController.clear();
      _showItemsError = false;
    });
  }

  Future<void> _renameItem(ChecklistItem item) async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => _RenameDialog(
        name: item.name,
        validator: (value) => (value ?? '').trim().isEmpty
            ? 'Please enter a name'
            : _validateItem(value, except: item),
      ),
    );
    if (name == null || !mounted) return;
    _change(() => _items[_items.indexOf(item)] = item.copyWith(name: name));
  }

  void _moveItem(int oldIndex, int newIndex) {
    _change(() => _items.insert(newIndex, _items.removeAt(oldIndex)));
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
            colorName: _colorName,
            items: List.of(_items),
          ));
    if (!mounted) return;
    setState(() => _saving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error ?? 'Checklist saved')),
    );
    if (error == null) {
      if (_checklist == null && _uid != null) {
        _nameController.removeListener(_saveDraft);
        context.read<DraftService>().delete(_uid!);
      }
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
      colorName: _colorName,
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
              onChanged: (city) => _change(() => _city = city),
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
            const Text('COLOR', style: AppTextStyles.label),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final name in ChecklistColors.names) _colorButton(name),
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
            ReorderableListView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              onReorderItem: _moveItem,
              children: [
                for (var i = 0; i < _items.length; i++) _itemRow(i),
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

  Widget _itemRow(int index) {
    final item = _items[index];

    return Container(
      key: ObjectKey(item),
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          ReorderableDragStartListener(
            index: index,
            child: const Padding(
              padding: EdgeInsets.all(AppSpacing.sm),
              child: Icon(Icons.drag_handle, color: AppColors.textMuted),
            ),
          ),
          Expanded(child: Text(item.name, style: AppTextStyles.body)),
          IconButton(
            onPressed: () => _renameItem(item),
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Rename ${item.name}',
          ),
          IconButton(
            onPressed: () => _change(() => _items.removeAt(index)),
            icon: const Icon(Icons.close),
            tooltip: 'Remove ${item.name}',
          ),
        ],
      ),
    );
  }

  Widget _colorButton(String name) {
    final color = ChecklistColors.colorFor(name);

    return Tooltip(
      message: name,
      child: InkWell(
        onTap: () => _change(() => _colorName = name),
        customBorder: const CircleBorder(),
        child: CircleAvatar(
          backgroundColor: color,
          child: color == ChecklistColors.colorFor(_colorName)
              ? const Icon(Icons.check, color: AppColors.onPrimary)
              : null,
        ),
      ),
    );
  }

  Widget _iconButton(String name) {
    final selected = name == _iconName;

    return InkWell(
      onTap: () => _change(() => _iconName = name),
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

class _RenameDialog extends StatefulWidget {
  final String name;
  final String? Function(String?) validator;

  const _RenameDialog({required this.name, required this.validator});

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _controller = TextEditingController(text: widget.name);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _rename() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, _controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Rename item'),
      content: Form(
        key: _formKey,
        child: AppTextField(
          label: 'Item name',
          controller: _controller,
          validator: widget.validator,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _rename(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _rename,
          child: const Text('Rename'),
        ),
      ],
    );
  }
}
