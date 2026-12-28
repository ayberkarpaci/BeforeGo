import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:before_go/models/weather_info.dart';
import 'package:before_go/services/weather_cache_service.dart';

const _istanbul = WeatherInfo(
  city: 'Istanbul',
  rainChance: 70,
  maxTemperature: 16,
  minTemperature: 9,
);

void main() {
  final cache = WeatherCacheService();

  test('a saved forecast reads back with its time', () async {
    SharedPreferences.setMockInitialValues({});
    final time = DateTime(2026, 12, 28, 14, 30);

    await cache.save(_istanbul, time);
    final saved = await cache.load('Istanbul');

    expect(saved?.weather.rainChance, 70);
    expect(saved?.weather.maxTemperature, 16);
    expect(saved?.updatedAt, time);
  });

  test('each city is saved under its own key', () async {
    SharedPreferences.setMockInitialValues({});

    await cache.save(_istanbul, DateTime(2026, 12, 28));

    expect(await cache.load('Ankara'), isNull);
    expect(
      (await SharedPreferences.getInstance()).getString('weather_Istanbul'),
      isNotNull,
    );
  });

  test('a newer forecast replaces the old one', () async {
    SharedPreferences.setMockInitialValues({});

    await cache.save(_istanbul, DateTime(2026, 12, 27));
    await cache.save(
      const WeatherInfo(
        city: 'Istanbul',
        rainChance: 10,
        maxTemperature: 12,
        minTemperature: 3,
      ),
      DateTime(2026, 12, 28),
    );

    final saved = await cache.load('Istanbul');
    expect(saved?.weather.rainChance, 10);
    expect(saved?.updatedAt, DateTime(2026, 12, 28));
  });

  group('missing or invalid records are treated as nothing saved', () {
    Future<SavedWeather?> loadWith(Object value) async {
      SharedPreferences.setMockInitialValues({'weather_Istanbul': value});
      return cache.load('Istanbul');
    }

    test('nothing saved', () async {
      SharedPreferences.setMockInitialValues({});
      expect(await cache.load('Istanbul'), isNull);
    });

    test('text that is not JSON', () async {
      expect(await loadWith('not json {'), isNull);
    });

    test('JSON that is not an object', () async {
      expect(await loadWith('[1, 2, 3]'), isNull);
    });

    test('no update time', () async {
      expect(
        await loadWith('{"weather": {"city": "Istanbul", "rainChance": 70}}'),
        isNull,
      );
    });

    test('an update time that is not a date', () async {
      expect(
        await loadWith(
          '{"weather": {"city": "Istanbul"}, "updatedAt": "yesterday"}',
        ),
        isNull,
      );
    });

    test('no forecast inside', () async {
      expect(
        await loadWith('{"updatedAt": "2026-12-28T14:30:00.000"}'),
        isNull,
      );
    });

    test('a forecast saved for another city', () async {
      expect(
        await loadWith(
          '{"weather": {"city": "Ankara"}, "updatedAt": "2026-12-28T14:30:00.000"}',
        ),
        isNull,
      );
    });
  });

  test('a record with odd values still loads with safe defaults', () async {
    final saved = await () async {
      SharedPreferences.setMockInitialValues({
        'weather_Istanbul': '{"weather": {"city": "Istanbul", "rainChance": "lots"}, "updatedAt": "2026-12-28T14:30:00.000"}',
      });
      return cache.load('Istanbul');
    }();

    expect(saved?.weather.rainChance, 0);
    expect(saved?.weather.maxTemperature, isNull);
  });
}
