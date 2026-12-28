import 'package:flutter/foundation.dart';

import '../models/weather_info.dart';
import '../services/weather_cache_service.dart';
import '../services/weather_service.dart';

/// Today's weather for every city that a screen asked for. Each city has its
/// own loading and error state, so Home and Packing can show different
/// cities at the same time. A loaded city is not fetched again.
class WeatherProvider extends ChangeNotifier {
  WeatherProvider(
    this._service, {
    WeatherCacheService? cache,
    DateTime Function()? now,
  }) : _cache = cache ?? WeatherCacheService(),
       _now = now ?? DateTime.now;

  final WeatherService _service;
  final WeatherCacheService _cache;
  final DateTime Function() _now;

  final Map<String, WeatherInfo> _weather = {};
  final Set<String> _loading = {};
  final Map<String, String> _errors = {};

  WeatherInfo? weatherFor(String city) => _weather[city];

  bool isLoading(String city) => _loading.contains(city);

  String? errorFor(String city) => _errors[city];

  /// Loads the city once. Call it again after an error to retry.
  Future<void> load(String city) async {
    if (_weather.containsKey(city) || _loading.contains(city)) return;

    _loading.add(city);
    _errors.remove(city);
    notifyListeners();

    try {
      final weather = await _service.fetchToday(city);
      _weather[city] = weather;
      await _save(weather);
    } on WeatherException catch (e) {
      _errors[city] = e.message;
    } catch (_) {
      _errors[city] = WeatherService.failedMessage;
    } finally {
      _loading.remove(city);
      notifyListeners();
    }
  }

  // The saved copy is only a backup, so a failed save never hides the
  // forecast that was just downloaded.
  Future<void> _save(WeatherInfo weather) async {
    try {
      await _cache.save(weather, _now());
    } catch (_) {}
  }
}
