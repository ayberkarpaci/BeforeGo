import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/weather_info.dart';

/// A forecast read from the phone, with the time it was downloaded.
class SavedWeather {
  const SavedWeather(this.weather, this.updatedAt);

  final WeatherInfo weather;
  final DateTime updatedAt;
}

/// Keeps the last successful forecast of each city on the phone with Shared
/// Preferences, so the weather can still be shown offline. Only this class
/// touches these keys; WeatherProvider calls it.
class WeatherCacheService {
  static String key(String city) => 'weather_$city';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<void> save(WeatherInfo weather, DateTime updatedAt) async {
    final record = {
      'weather': weather.toMap(),
      'updatedAt': updatedAt.toIso8601String(),
    };
    await (await _prefs).setString(key(weather.city), jsonEncode(record));
  }

  /// The saved forecast for [city], or null when there is none. A broken or
  /// half written record is treated as if nothing was saved.
  Future<SavedWeather?> load(String city) async {
    final saved = (await _prefs).getString(key(city));
    if (saved == null) return null;
    try {
      final data = jsonDecode(saved);
      if (data is Map<String, dynamic>) {
        final weather = data['weather'];
        final updatedAt = DateTime.tryParse('${data['updatedAt']}');
        if (weather is Map<String, dynamic> && updatedAt != null) {
          final info = WeatherInfo.fromMap(weather);
          if (info != null && info.city == city) {
            return SavedWeather(info, updatedAt);
          }
        }
      }
    } on FormatException {
      // Falls through to null, as if nothing was saved.
    }
    return null;
  }
}
