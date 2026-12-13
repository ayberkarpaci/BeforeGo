import 'package:flutter/foundation.dart';

import '../models/weather_info.dart';
import '../services/weather_service.dart';

/// Today's weather for every city that a screen asked for. Each city has its
/// own loading and error state, so Home and Packing can show different
/// cities at the same time. A loaded city is not fetched again.
class WeatherProvider extends ChangeNotifier {
  WeatherProvider(this._service);

  final WeatherService _service;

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
      _weather[city] = await _service.fetchToday(city);
    } on WeatherException catch (e) {
      _errors[city] = e.message;
    } catch (_) {
      _errors[city] = WeatherService.failedMessage;
    } finally {
      _loading.remove(city);
      notifyListeners();
    }
  }
}
