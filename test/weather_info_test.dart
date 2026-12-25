import 'package:flutter_test/flutter_test.dart';

import 'package:before_go/models/weather_info.dart';

void main() {
  test('reads today from an Open-Meteo forecast', () {
    final weather = WeatherInfo.fromJson({
      'daily': {
        'time': ['2026-12-04'],
        'temperature_2m_max': [16.4],
        'temperature_2m_min': [9.1],
        'precipitation_probability_max': [70],
      },
    }, 'Istanbul');

    expect(weather.city, 'Istanbul');
    expect(weather.rainChance, 70);
    expect(weather.maxTemperature, 16.4);
    expect(weather.minTemperature, 9.1);
    expect(weather.suggestedItems, ['Umbrella']);
  });

  test('uses only the first day when more days are returned', () {
    final weather = WeatherInfo.fromJson({
      'daily': {
        'temperature_2m_max': [30, 10],
        'temperature_2m_min': [20, 0],
        'precipitation_probability_max': [10, 90],
      },
    }, 'Ankara');

    expect(weather.rainChance, 10);
    expect(weather.suggestedItems, ['Water bottle']);
  });

  test('empty response does not throw and suggests nothing', () {
    final weather = WeatherInfo.fromJson({}, 'Tekirdağ');

    expect(weather.rainChance, 0);
    expect(weather.maxTemperature, isNull);
    expect(weather.minTemperature, isNull);
    expect(weather.suggestedItems, isEmpty);
  });

  test('null, empty and wrongly typed values are skipped', () {
    final weather = WeatherInfo.fromJson({
      'daily': {
        'temperature_2m_max': [],
        'temperature_2m_min': [null],
        'precipitation_probability_max': ['70'],
      },
    }, 'Istanbul');

    expect(weather.rainChance, 0);
    expect(weather.maxTemperature, isNull);
    expect(weather.minTemperature, isNull);
  });

  test('daily that is not a map does not throw', () {
    final weather = WeatherInfo.fromJson({'daily': 'oops'}, 'Istanbul');

    expect(weather.suggestedItems, isEmpty);
  });

  test('cold day suggests gloves and scarf', () {
    final weather = WeatherInfo.fromJson({
      'daily': {
        'temperature_2m_max': [6],
        'temperature_2m_min': [-2],
        'precipitation_probability_max': [0],
      },
    }, 'Ankara');

    expect(weather.minTemperature, -2.0);
    expect(weather.suggestedItems, ['Gloves and scarf']);
  });

  group('toMap and fromMap', () {
    test('a saved forecast reads back the same', () {
      const weather = WeatherInfo(
        city: 'Istanbul',
        rainChance: 70,
        maxTemperature: 16.5,
        minTemperature: 9,
      );

      final copy = WeatherInfo.fromMap(weather.toMap())!;

      expect(copy.city, 'Istanbul');
      expect(copy.rainChance, 70);
      expect(copy.maxTemperature, 16.5);
      expect(copy.minTemperature, 9);
    });

    test('missing temperatures stay null', () {
      const weather = WeatherInfo(
        city: 'Ankara',
        rainChance: 10,
        maxTemperature: null,
        minTemperature: null,
      );

      final copy = WeatherInfo.fromMap(weather.toMap())!;

      expect(copy.maxTemperature, isNull);
      expect(copy.minTemperature, isNull);
    });

    test('a record without a city is ignored', () {
      expect(WeatherInfo.fromMap({'rainChance': 50}), isNull);
      expect(WeatherInfo.fromMap({'city': 42}), isNull);
    });

    test('wrongly typed values fall back instead of throwing', () {
      final copy = WeatherInfo.fromMap({
        'city': 'Istanbul',
        'rainChance': 'a lot',
        'maxTemperature': '30',
      })!;

      expect(copy.rainChance, 0);
      expect(copy.maxTemperature, isNull);
    });
  });
}
