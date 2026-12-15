import 'package:before_go/models/weather_info.dart';
import 'package:before_go/services/weather_service.dart';

/// Answers from memory instead of Open-Meteo. A city that is not in
/// [weather] gives "City not found".
class FakeWeatherService extends WeatherService {
  FakeWeatherService([Map<String, WeatherInfo>? weather])
    : weather = weather ?? sampleWeather;

  final Map<String, WeatherInfo> weather;
  int calls = 0;

  /// When set, every call fails with this message.
  String? failWith;

  @override
  Future<WeatherInfo> fetchToday(String city) async {
    calls++;
    if (failWith != null) throw WeatherException(failWith!);
    final info = weather[city];
    if (info == null) {
      throw const WeatherException(WeatherService.notFoundMessage);
    }
    return info;
  }
}

const Map<String, WeatherInfo> sampleWeather = {
  'Istanbul': WeatherInfo(
    city: 'Istanbul',
    rainChance: 70,
    maxTemperature: 16,
    minTemperature: 9,
  ),
  'Tekirdağ': WeatherInfo(
    city: 'Tekirdağ',
    rainChance: 20,
    maxTemperature: 14,
    minTemperature: 4,
  ),
  'Ankara': WeatherInfo(
    city: 'Ankara',
    rainChance: 10,
    maxTemperature: 12,
    minTemperature: 2,
  ),
};
