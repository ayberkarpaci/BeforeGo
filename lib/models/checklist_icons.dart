import 'package:flutter/material.dart';

class ChecklistIcons {
  ChecklistIcons._();

  static const List<String> names = ['library', 'gym', 'trip', 'lab', 'work'];

  static IconData iconFor(String name) {
    switch (name) {
      case 'gym':
        return Icons.fitness_center;
      case 'trip':
        return Icons.card_travel;
      case 'lab':
        return Icons.science_outlined;
      case 'work':
        return Icons.work_outline;
      default:
        return Icons.local_library_outlined;
    }
  }

  static String coverFor(String name) {
    switch (name) {
      case 'gym':
        return 'https://images.unsplash.com/photo-1517836357463-d25dfeac3438?w=400&h=300&fit=crop&q=80';
      case 'trip':
        return 'https://images.unsplash.com/photo-1469854523086-cc02fe5d8800?w=400&h=300&fit=crop&q=80';
      case 'lab':
        return 'https://images.unsplash.com/photo-1532094349884-543bc11b234d?w=400&h=300&fit=crop&q=80';
      case 'work':
        return 'https://images.unsplash.com/photo-1487017159836-4e23ece2e4cf?w=400&h=300&fit=crop&q=80';
      default:
        return 'https://images.unsplash.com/photo-1521587760476-6c12a4b040da?w=400&h=300&fit=crop&q=80';
    }
  }
}
