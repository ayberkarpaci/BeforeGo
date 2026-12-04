import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import '../utils/app_spacing.dart';
import '../utils/app_text_styles.dart';
import 'secondary_button.dart';

/// Centered message for a screen or section that has nothing to show:
/// an empty list or a failed load. Every screen that loads data uses this,
/// so empty and error states look the same across the app.
///
/// ```dart
/// if (p.error != null) {
///   return StateMessage.error(p.error!, onRetry: p.retry);
/// }
/// if (p.checklists.isEmpty) {
///   return const StateMessage.empty('No checklists yet');
/// }
/// ```
class StateMessage extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String message;
  final String? details;
  final String? actionLabel;
  final VoidCallback? onAction;

  const StateMessage({
    super.key,
    required this.icon,
    required this.message,
    this.iconColor = AppColors.textMuted,
    this.details,
    this.actionLabel,
    this.onAction,
  });

  /// Nothing has been added yet. [details] can tell the user what to do next,
  /// and [actionLabel] with [onAction] adds a button for it.
  const StateMessage.empty(
    this.message, {
    super.key,
    this.icon = Icons.inbox_outlined,
    this.details,
    this.actionLabel,
    this.onAction,
  }) : iconColor = AppColors.textMuted;

  /// Loading failed. [message] is the text the provider returned; when
  /// [onRetry] is given a "Try again" button calls it.
  const StateMessage.error(
    this.message, {
    super.key,
    VoidCallback? onRetry,
    this.details,
  })  : icon = Icons.cloud_off_outlined,
        iconColor = AppColors.error,
        actionLabel = onRetry == null ? null : 'Try again',
        onAction = onRetry;

  @override
  Widget build(BuildContext context) {
    final showAction = actionLabel != null && onAction != null;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: iconColor),
            const SizedBox(height: AppSpacing.md),
            Text(
              message,
              style: AppTextStyles.heading,
              textAlign: TextAlign.center,
            ),
            if (details != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                details!,
                style: AppTextStyles.caption,
                textAlign: TextAlign.center,
              ),
            ],
            if (showAction) ...[
              const SizedBox(height: AppSpacing.lg),
              SecondaryButton(label: actionLabel!, onPressed: onAction),
            ],
          ],
        ),
      ),
    );
  }
}
