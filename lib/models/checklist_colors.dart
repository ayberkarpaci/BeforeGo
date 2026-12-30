import 'package:flutter/material.dart';

import '../utils/app_colors.dart';

class ChecklistColors {
  ChecklistColors._();

  static const List<String> names = ['green', 'blue', 'purple', 'orange', 'red'];

  static Color colorFor(String name) {
    switch (name) {
      case 'blue':
        return const Color(0xFF1565C0);
      case 'purple':
        return const Color(0xFF6A3FA0);
      case 'orange':
        return const Color(0xFFB85C00);
      case 'red':
        return const Color(0xFFB3261E);
      default:
        return AppColors.primary;
    }
  }
}
