import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/settings_provider.dart';
import '../routes.dart';
import '../utils/app_colors.dart';
import '../utils/app_spacing.dart';
import '../utils/app_text_styles.dart';
import '../widgets/secondary_button.dart';

/// Third tab: saved weather cities, preferences and log out.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _remindersOn = false;
  bool _darkModeOn = false;

  Future<void> _addCity() async {
    final settings = context.read<SettingsProvider>();
    final city = await showDialog<String>(
      context: context,
      builder: (context) => _AddCityDialog(isSaved: settings.hasCity),
    );
    if (city == null || !mounted) return;
    final error = await settings.addCity(city);
    _showResult(error ?? '“$city” added');
  }

  Future<void> _removeCity(String city) async {
    final error = await context.read<SettingsProvider>().removeCity(city);
    _showResult(error ?? '“$city” removed');
  }

  Future<void> _setDefaultCity(String city) async {
    final settings = context.read<SettingsProvider>();
    if (city == settings.defaultCity) return;
    final error = await settings.setDefaultCity(city);
    _showResult(error ?? '$city is now the default city');
  }

  void _showResult(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _confirmLogOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text(
          'You will need to log in again to see your checklists.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await context.read<AuthProvider>().logOut();
    if (!mounted) return;
    // Removing every route means the back button cannot open Home again.
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final cities = settings.cities;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: AppSpacing.page,
        children: [
          Text(
            'Signed in as ${context.watch<AuthProvider>().user?.email ?? ''}',
            style: AppTextStyles.caption,
          ),
          const SizedBox(height: AppSpacing.lg),
          const _SectionLabel('Weather cities'),
          const Text(
            'Each checklist uses one of these cities for its weather tip. '
            'Tap a city to make it the default.',
            style: AppTextStyles.caption,
          ),
          const SizedBox(height: AppSpacing.sm),
          if (settings.error != null)
            _LoadErrorCard(message: settings.error!, onRetry: settings.load),
          Card(
            child: !settings.isLoaded
                ? const Padding(
                    padding: EdgeInsets.all(AppSpacing.lg),
                    child: Center(child: CircularProgressIndicator()),
                  )
                : Column(
                    children: [
                      for (final city in cities) ...[
                        _CityTile(
                          city: city,
                          isDefault: city == settings.defaultCity,
                          canRemove: cities.length > 1,
                          onSelect: () => _setDefaultCity(city),
                          onRemove: () => _removeCity(city),
                        ),
                        if (city != cities.last) const Divider(),
                      ],
                    ],
                  ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: settings.isLoaded ? _addCity : null,
              icon: const Icon(Icons.add),
              label: const Text('Add city'),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const _SectionLabel('Preferences'),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Reminder notifications', style: AppTextStyles.body),
                  subtitle: const Text('Coming in a later step', style: AppTextStyles.caption),
                  value: _remindersOn,
                  onChanged: (value) => setState(() => _remindersOn = value),
                ),
                const Divider(),
                SwitchListTile(
                  title: const Text('Dark mode', style: AppTextStyles.body),
                  subtitle: const Text('Coming in a later step', style: AppTextStyles.caption),
                  value: _darkModeOn,
                  onChanged: (value) => setState(() => _darkModeOn = value),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          SecondaryButton(label: 'Log out', onPressed: _confirmLogOut),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Text(text.toUpperCase(), style: AppTextStyles.label),
    );
  }
}

/// Shown above the city list when the saved cities could not be read.
class _LoadErrorCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _LoadErrorCard({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.cloud_off_outlined, color: AppColors.error),
        title: Text(message, style: AppTextStyles.body),
        trailing: TextButton(onPressed: onRetry, child: const Text('Try again')),
      ),
    );
  }
}

class _CityTile extends StatelessWidget {
  final String city;
  final bool isDefault;
  final bool canRemove;
  final VoidCallback onSelect;
  final VoidCallback onRemove;

  const _CityTile({
    required this.city,
    required this.isDefault,
    required this.canRemove,
    required this.onSelect,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onSelect,
      leading: Icon(
        isDefault ? Icons.star : Icons.location_on_outlined,
        color: isDefault ? AppColors.primary : AppColors.textMuted,
      ),
      title: Text(city, style: AppTextStyles.body),
      subtitle: isDefault ? const Text('Default', style: AppTextStyles.caption) : null,
      trailing: IconButton(
        onPressed: canRemove ? onRemove : null,
        icon: const Icon(Icons.close),
        tooltip: 'Remove $city',
      ),
    );
  }
}

/// Asks for a city name and returns it, or null when cancelled.
class _AddCityDialog extends StatefulWidget {
  /// Whether a city with this name (any letter case) is already saved.
  final bool Function(String name) isSaved;

  const _AddCityDialog({required this.isSaved});

  @override
  State<_AddCityDialog> createState() => _AddCityDialogState();
}

class _AddCityDialogState extends State<_AddCityDialog> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? _validate(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Please enter a city name';
    if (widget.isSaved(name)) return 'This city is already saved';
    return null;
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      Navigator.pop(context, _controller.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add city'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'City name',
            hintText: 'e.g. Izmir',
          ),
          validator: _validate,
          onFieldSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(onPressed: _submit, child: const Text('Add')),
      ],
    );
  }
}
