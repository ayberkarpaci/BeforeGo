import 'package:flutter_test/flutter_test.dart';

import 'package:before_go/providers/weather_provider.dart';
import 'package:before_go/services/weather_cache_service.dart';
import 'package:before_go/services/weather_service.dart';

import 'helpers/fake_weather_cache_service.dart';
import 'helpers/fake_weather_service.dart';

void main() {
  test('loads a city and shows loading while it waits', () async {
    final provider = WeatherProvider(
      FakeWeatherService(),
      cache: FakeWeatherCacheService(),
    );

    final loading = provider.load('Istanbul');
    expect(provider.isLoading('Istanbul'), isTrue);
    await loading;

    expect(provider.isLoading('Istanbul'), isFalse);
    expect(provider.weatherFor('Istanbul')?.rainChance, 70);
    expect(provider.errorFor('Istanbul'), isNull);
  });

  test('does not fetch a loaded city again', () async {
    final service = FakeWeatherService();
    final provider = WeatherProvider(service, cache: FakeWeatherCacheService());

    await provider.load('Istanbul');
    await provider.load('Istanbul');

    expect(service.calls, 1);
  });

  test('keeps an error per city', () async {
    final provider = WeatherProvider(
      FakeWeatherService(),
      cache: FakeWeatherCacheService(),
    );

    await provider.load('Istanbul');
    await provider.load('Nowhereville');

    expect(provider.errorFor('Nowhereville'), WeatherService.notFoundMessage);
    expect(provider.weatherFor('Nowhereville'), isNull);
    expect(provider.errorFor('Istanbul'), isNull);
  });

  test('can retry after an error', () async {
    final service = FakeWeatherService()
      ..failWith = WeatherService.failedMessage;
    final provider = WeatherProvider(service, cache: FakeWeatherCacheService());

    await provider.load('Istanbul');
    expect(provider.errorFor('Istanbul'), WeatherService.failedMessage);

    service.failWith = null;
    await provider.load('Istanbul');

    expect(provider.errorFor('Istanbul'), isNull);
    expect(provider.weatherFor('Istanbul'), isNotNull);
  });

  test('saves a downloaded forecast with its time', () async {
    final cache = FakeWeatherCacheService();
    final time = DateTime(2026, 12, 28, 14, 30);
    final provider = WeatherProvider(
      FakeWeatherService(),
      cache: cache,
      now: () => time,
    );

    await provider.load('Istanbul');

    expect(cache.saved['Istanbul']?.weather.rainChance, 70);
    expect(cache.saved['Istanbul']?.updatedAt, time);
  });

  test('does not save anything when the download fails', () async {
    final cache = FakeWeatherCacheService();
    final provider = WeatherProvider(FakeWeatherService(), cache: cache);

    await provider.load('Nowhereville');

    expect(cache.saved, isEmpty);
  });

  group('saved forecast', () {
    final savedTime = DateTime(2026, 12, 28, 14, 30);
    FakeWeatherCacheService cacheWithIstanbul() => FakeWeatherCacheService({
      'Istanbul': SavedWeather(sampleWeather['Istanbul']!, savedTime),
    });

    test('is shown with its time when the download fails', () async {
      final service = FakeWeatherService()
        ..failWith = WeatherService.failedMessage;
      final provider = WeatherProvider(service, cache: cacheWithIstanbul());

      await provider.load('Istanbul');

      expect(provider.weatherFor('Istanbul')?.rainChance, 70);
      expect(provider.savedAt('Istanbul'), savedTime);
      expect(provider.errorFor('Istanbul'), isNull);
    });

    test('without one the error stays', () async {
      final service = FakeWeatherService()
        ..failWith = WeatherService.failedMessage;
      final provider = WeatherProvider(
        service,
        cache: FakeWeatherCacheService(),
      );

      await provider.load('Istanbul');

      expect(provider.weatherFor('Istanbul'), isNull);
      expect(provider.errorFor('Istanbul'), WeatherService.failedMessage);
    });

    test('is replaced by a fresh download on the next try', () async {
      final service = FakeWeatherService()
        ..failWith = WeatherService.failedMessage;
      final provider = WeatherProvider(service, cache: cacheWithIstanbul());
      await provider.load('Istanbul');

      service.failWith = null;
      await provider.load('Istanbul');

      expect(provider.savedAt('Istanbul'), isNull);
      expect(service.calls, 2);
    });
  });

  group('connection coming back', () {
    test('downloads a city that showed a saved copy', () async {
      final service = FakeWeatherService()
        ..failWith = WeatherService.failedMessage;
      final cache = FakeWeatherCacheService({
        'Istanbul': SavedWeather(
          sampleWeather['Istanbul']!,
          DateTime(2026, 12, 29, 9),
        ),
      });
      final provider = WeatherProvider(service, cache: cache)..setOffline(true);
      await provider.load('Istanbul');
      expect(provider.savedAt('Istanbul'), isNotNull);

      service.failWith = null;
      provider.setOffline(false);
      await Future<void>.delayed(Duration.zero);

      expect(provider.savedAt('Istanbul'), isNull);
      expect(service.calls, 2);
    });

    test('downloads a city that showed an error', () async {
      final service = FakeWeatherService()
        ..failWith = WeatherService.failedMessage;
      final provider = WeatherProvider(
        service,
        cache: FakeWeatherCacheService(),
      )..setOffline(true);
      await provider.load('Istanbul');

      service.failWith = null;
      provider.setOffline(false);
      await Future<void>.delayed(Duration.zero);

      expect(provider.errorFor('Istanbul'), isNull);
      expect(provider.weatherFor('Istanbul'), isNotNull);
    });

    test(
      'leaves fresh cities alone and does nothing while still offline',
      () async {
        final service = FakeWeatherService();
        final provider = WeatherProvider(
          service,
          cache: FakeWeatherCacheService(),
        );
        await provider.load('Istanbul');

        provider.setOffline(false);
        provider.setOffline(true);
        provider.setOffline(false);
        await Future<void>.delayed(Duration.zero);

        expect(service.calls, 1);
      },
    );
  });

  group('new day', () {
    test('downloads again when the forecast is from yesterday', () async {
      var now = DateTime(2026, 12, 29, 23, 50);
      final service = FakeWeatherService();
      final provider = WeatherProvider(
        service,
        cache: FakeWeatherCacheService(),
        now: () => now,
      );
      await provider.load('Istanbul');

      now = DateTime(2026, 12, 30, 8, 0);
      await provider.load('Istanbul');

      expect(service.calls, 2);
    });

    test('does not download again on the same day', () async {
      var now = DateTime(2026, 12, 30, 8, 0);
      final service = FakeWeatherService();
      final provider = WeatherProvider(
        service,
        cache: FakeWeatherCacheService(),
        now: () => now,
      );
      await provider.load('Istanbul');

      now = DateTime(2026, 12, 30, 22, 0);
      await provider.load('Istanbul');

      expect(service.calls, 1);
    });
  });
}
