import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/weather_info.dart';
import '../providers/weather_provider.dart';
import '../utils/app_colors.dart';
import '../utils/app_date_utils.dart';
import '../utils/app_spacing.dart';
import '../utils/app_text_styles.dart';

class WeatherBanner extends StatelessWidget {
  final WeatherInfo weather;
  final ValueChanged<String>? onAddItem;

  /// Set when the forecast is a saved copy, shown as "Updated 14:30".
  final DateTime? updatedAt;

  const WeatherBanner({
    super.key,
    required this.weather,
    this.onAddItem,
    this.updatedAt,
  });

  /// "Updated 14:30", or "Updated 27 Dec 14:30" for an older day.
  static String updatedLabel(DateTime time, {DateTime? now}) {
    final today = now ?? DateTime.now();
    final clock =
        '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    final sameDay =
        time.year == today.year &&
        time.month == today.month &&
        time.day == today.day;
    return sameDay
        ? 'Updated $clock'
        : 'Updated ${AppDateUtils.shortDate(time)} $clock';
  }

  Icon buildWeatherIcon(List<String> suggestions) {
    if (suggestions.isEmpty) {
      return Icon(Icons.cloud_outlined, color: AppColors.primary);
    } else if (suggestions[0] == 'Umbrella') {
      return Icon(Icons.umbrella_outlined, color: AppColors.primary);
    } else if (suggestions[0] == 'Water bottle') {
      return Icon(Icons.wb_sunny_outlined, color: AppColors.primary);
    } else if (suggestions[0] == 'Gloves and scarf') {
      return Icon(Icons.ac_unit, color: AppColors.primary);
    }
    return Icon(Icons.cloud_outlined, color: AppColors.primary);
  }

  @override
  Widget build(BuildContext context) {
    final List<String> suggestions = weather.suggestedItems;
    final bool hasSuggestions = suggestions.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          buildWeatherIcon(suggestions),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${weather.city} today: rain ${weather.rainChance}%',
                  style: AppTextStyles.bodyBold,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  hasSuggestions
                      ? 'Take: ${suggestions.join(', ')}'
                      : 'No extra items needed today.',
                  style: AppTextStyles.caption,
                ),
                if (updatedAt != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(updatedLabel(updatedAt!), style: AppTextStyles.caption),
                ],
              ],
            ),
          ),
          if (onAddItem != null && hasSuggestions)
            Padding(
              padding: const EdgeInsets.only(left: AppSpacing.xs),
              child: TextButton(
                onPressed: () => onAddItem!(suggestions[0]),
                child: const Text('+ Add'),
              ),
            ),
        ],
      ),
    );
  }
}

/// The weather banner for [city], read from WeatherProvider. Starts loading
/// the forecast when it is first shown or the city changes, and shows a
/// small loading row or the error with a Retry button until it arrives.
class CityWeatherBanner extends StatefulWidget {
  final String city;
  final ValueChanged<String>? onAddItem;

  const CityWeatherBanner({super.key, required this.city, this.onAddItem});

  @override
  State<CityWeatherBanner> createState() => _CityWeatherBannerState();
}

class _CityWeatherBannerState extends State<CityWeatherBanner>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Coming back to the app may be on a new day; the provider only downloads
  // again when the forecast is not from today.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  @override
  void didUpdateWidget(CityWeatherBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.city != widget.city) _load();
  }

  // Loading notifies listeners, so it starts after this frame is built.
  void _load() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<WeatherProvider>().load(widget.city);
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WeatherProvider>();
    final weather = provider.weatherFor(widget.city);
    if (weather != null) {
      return WeatherBanner(
        weather: weather,
        onAddItem: widget.onAddItem,
        updatedAt: provider.savedAt(widget.city),
      );
    }

    final error = provider.errorFor(widget.city);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: error == null
          ? Row(
              children: [
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Loading weather for ${widget.city}...',
                    style: AppTextStyles.caption,
                  ),
                ),
              ],
            )
          : Row(
              children: [
                Icon(Icons.cloud_off_outlined, color: AppColors.primary),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    '${widget.city}: $error',
                    style: AppTextStyles.caption,
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      context.read<WeatherProvider>().load(widget.city),
                  child: const Text('Retry'),
                ),
              ],
            ),
    );
  }
}
