import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/settings_provider.dart';

class CityDropdown extends StatelessWidget {
  final String value;

  /// The edited checklist's own city. It is listed even when it is not one of
  /// the cities saved on this phone.
  final String? checklistCity;
  final ValueChanged<String> onChanged;

  const CityDropdown({
    super.key,
    required this.value,
    this.checklistCity,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final saved = context.watch<SettingsProvider>().cities;
    final own = checklistCity ?? '';
    final cities = [
      ...saved,
      if (own.isNotEmpty && !saved.contains(own)) own,
    ];

    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: const InputDecoration(labelText: 'Weather city'),
      items: [
        for (final city in cities)
          DropdownMenuItem(value: city, child: Text(city)),
      ],
      onChanged: (city) {
        if (city != null) onChanged(city);
      },
    );
  }
}
