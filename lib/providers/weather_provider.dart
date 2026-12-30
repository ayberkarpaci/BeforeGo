import 'package:flutter/foundation.dart';

import '../models/weather_info.dart';
import '../services/weather_cache_service.dart';
import '../services/weather_service.dart';

/// Today's weather for every city that a screen asked for. Each city has its
/// own loading and error state, so Home and Packing can show different
/// cities at the same time. A loaded city is not fetched again. When the
/// download fails, the last forecast saved on the phone is shown instead,
/// with the time it was downloaded. On a new day the forecast is downloaded
/// again, because yesterday's tip is no longer right.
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
  final Map<String, DateTime> _savedAt = {};
  final Map<String, DateTime> _downloadedOn = {};

  WeatherInfo? weatherFor(String city) => _weather[city];

  bool isLoading(String city) => _loading.contains(city);

  String? errorFor(String city) => _errors[city];

  /// When the shown forecast of [city] was downloaded, if it is a saved copy
  /// from the phone. Null for a forecast that was just downloaded.
  DateTime? savedAt(String city) => _savedAt[city];

  bool _offline = false;

  /// Called with the connection state. When the connection comes back,
  /// every city that shows a saved copy or an error is downloaded again.
  void setOffline(bool offline) {
    final cameBack = _offline && !offline;
    _offline = offline;
    if (!cameBack) return;
    final stale = {..._savedAt.keys, ..._errors.keys};
    for (final city in stale) {
      load(city);
    }
  }

  /// Loads the city once. Call it again after an error, or while a saved
  /// copy is shown, to try the download again.
  Future<void> load(String city) async {
    final fresh =
        _weather.containsKey(city) &&
        !_savedAt.containsKey(city) &&
        _isToday(_downloadedOn[city]);
    if (fresh || _loading.contains(city)) return;

    _loading.add(city);
    _errors.remove(city);
    notifyListeners();

    try {
      final weather = await _service.fetchToday(city);
      _weather[city] = weather;
      _savedAt.remove(city);
      _downloadedOn[city] = _now();
      await _save(weather);
    } on WeatherException catch (e) {
      await _showSavedOr(city, e.message);
    } catch (_) {
      await _showSavedOr(city, WeatherService.failedMessage);
    } finally {
      _loading.remove(city);
      notifyListeners();
    }
  }

  bool _isToday(DateTime? time) {
    if (time == null) return false;
    final now = _now();
    return time.year == now.year &&
        time.month == now.month &&
        time.day == now.day;
  }

  // Shows the last saved forecast; without one the error stays visible.
  Future<void> _showSavedOr(String city, String error) async {
    SavedWeather? saved;
    try {
      saved = await _cache.load(city);
    } catch (_) {}
    if (saved == null) {
      if (!_weather.containsKey(city)) _errors[city] = error;
      return;
    }
    _weather[city] = saved.weather;
    _savedAt[city] = saved.updatedAt;
  }

  // The saved copy is only a backup, so a failed save never hides the
  // forecast that was just downloaded.
  Future<void> _save(WeatherInfo weather) async {
    try {
      await _cache.save(weather, _now());
    } catch (_) {}
  }
}
