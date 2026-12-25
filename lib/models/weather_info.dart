/// Today's forecast for one city.
class WeatherInfo {
  final String city;

  /// Chance of rain in percent (0-100).
  final int rainChance;

  /// Null when the forecast did not include it. The temperature rules are
  /// then skipped instead of guessing a value.
  final double? maxTemperature;
  final double? minTemperature;

  const WeatherInfo({
    required this.city,
    required this.rainChance,
    required this.maxTemperature,
    required this.minTemperature,
  });

  /// Reads an Open-Meteo forecast response, for example
  /// `{"daily": {"temperature_2m_max": [16.2], "temperature_2m_min": [9.1],
  /// "precipitation_probability_max": [70]}}`. Only today's value (the first
  /// one in each list) is used. Missing or wrongly typed values do not throw.
  factory WeatherInfo.fromJson(Map<String, dynamic> json, String city) {
    final daily = json['daily'];
    final days = daily is Map<String, dynamic> ? daily : <String, dynamic>{};

    num? firstNumber(String key) {
      final values = days[key];
      if (values is List && values.isNotEmpty && values.first is num) {
        return values.first as num;
      }
      return null;
    }

    final rain = firstNumber('precipitation_probability_max');
    return WeatherInfo(
      city: city,
      rainChance: rain == null ? 0 : rain.round().clamp(0, 100),
      maxTemperature: firstNumber('temperature_2m_max')?.toDouble(),
      minTemperature: firstNumber('temperature_2m_min')?.toDouble(),
    );
  }

  /// Saved on the phone as JSON so the last forecast can be shown offline.
  Map<String, dynamic> toMap() => {
        'city': city,
        'rainChance': rainChance,
        'maxTemperature': maxTemperature,
        'minTemperature': minTemperature,
      };

  /// Reads a saved forecast. Returns null when the city is missing, so a
  /// broken record is treated as if nothing was saved. Other missing or
  /// wrongly typed values fall back like [WeatherInfo.fromJson].
  static WeatherInfo? fromMap(Map<String, dynamic> map) {
    final city = map['city'];
    if (city is! String || city.isEmpty) return null;
    final rain = map['rainChance'];
    final max = map['maxTemperature'];
    final min = map['minTemperature'];
    return WeatherInfo(
      city: city,
      rainChance: rain is num ? rain.round().clamp(0, 100) : 0,
      maxTemperature: max is num ? max.toDouble() : null,
      minTemperature: min is num ? min.toDouble() : null,
    );
  }

  /// Extra items suggested by the three fixed weather rules.
  List<String> get suggestedItems => [
        if (rainChance >= 50) 'Umbrella',
        if ((maxTemperature ?? double.negativeInfinity) >= 28) 'Water bottle',
        if ((minTemperature ?? double.infinity) <= 5) 'Gloves and scarf',
      ];
}
