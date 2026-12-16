import '../models/checklist_item.dart';
import '../models/packing_session.dart';

class ScoreCalculator {
  const ScoreCalculator._();

  static List<ChecklistItem> recalculate(
    List<ChecklistItem> items,
    List<PackingSession> sessions,
  ) {
    final List<PackingSession> sortedSessions =
        List<PackingSession>.from(sessions);
    for (int i = 0; i < sortedSessions.length; i++) {
      for (int j = i + 1; j < sortedSessions.length; j++) {
        if (sortedSessions[j].packedAt.millisecondsSinceEpoch >
            sortedSessions[i].packedAt.millisecondsSinceEpoch) {
          final PackingSession temp = sortedSessions[i];
          sortedSessions[i] = sortedSessions[j];
          sortedSessions[j] = temp;
        }
      }
    }

    final List<ChecklistItem> updatedItems = <ChecklistItem>[];
    for (final ChecklistItem item in items) {
      int totalForgets = 0;
      int recentForgets = 0;

      for (int i = 0; i < sortedSessions.length; i++) {
        final List<String> forgottenIds = sortedSessions[i].forgottenItemIds;
        for (final String forgottenId in forgottenIds) {
          if (forgottenId == item.id) {
            totalForgets++;
            if (i < 5) {
              recentForgets++;
            }
          }
        }
      }

      updatedItems.add(
        ChecklistItem(
          id: item.id,
          name: item.name,
          totalForgets: totalForgets,
          recentForgets: recentForgets,
        ),
      );
    }

    return updatedItems;
  }
}