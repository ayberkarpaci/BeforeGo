import 'package:before_go/models/weather_info.dart';
import 'package:before_go/services/weather_cache_service.dart';

/// Saved forecasts kept in memory instead of Shared Preferences.
class FakeWeatherCacheService extends WeatherCacheService {
  FakeWeatherCacheService([Map<String, SavedWeather>? saved])
    : saved = saved ?? {};

  final Map<String, SavedWeather> saved;

  @override
  Future<void> save(WeatherInfo weather, DateTime updatedAt) async {
    saved[weather.city] = SavedWeather(weather, updatedAt);
  }

  @override
  Future<SavedWeather?> load(String city) async => saved[city];
}
