import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/connectivity_provider.dart';
import '../utils/app_colors.dart';
import '../utils/app_spacing.dart';
import '../utils/app_text_styles.dart';

/// A thin bar shown while the phone is offline. Takes no space when online.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  static const message =
      "You're offline. Showing saved data. Changes will sync later.";

  @override
  Widget build(BuildContext context) {
    final offline = context.watch<ConnectivityProvider>().isOffline;
    if (!offline) return const SizedBox.shrink();

    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        color: AppColors.primaryLight,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            Icon(Icons.wifi_off, size: 18, color: AppColors.primary),
            const SizedBox(width: AppSpacing.sm),
            const Expanded(child: Text(message, style: AppTextStyles.caption)),
          ],
        ),
      ),
    );
  }
}
