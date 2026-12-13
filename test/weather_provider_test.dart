import 'package:flutter_test/flutter_test.dart';

import 'package:before_go/providers/weather_provider.dart';
import 'package:before_go/services/weather_service.dart';

import 'helpers/fake_weather_service.dart';

void main() {
  test('loads a city and shows loading while it waits', () async {
    final provider = WeatherProvider(FakeWeatherService());

    final loading = provider.load('Istanbul');
    expect(provider.isLoading('Istanbul'), isTrue);
    await loading;

    expect(provider.isLoading('Istanbul'), isFalse);
    expect(provider.weatherFor('Istanbul')?.rainChance, 70);
    expect(provider.errorFor('Istanbul'), isNull);
  });

  test('does not fetch a loaded city again', () async {
    final service = FakeWeatherService();
    final provider = WeatherProvider(service);

    await provider.load('Istanbul');
    await provider.load('Istanbul');

    expect(service.calls, 1);
  });

  test('keeps an error per city', () async {
    final provider = WeatherProvider(FakeWeatherService());

    await provider.load('Istanbul');
    await provider.load('Nowhereville');

    expect(provider.errorFor('Nowhereville'), WeatherService.notFoundMessage);
    expect(provider.weatherFor('Nowhereville'), isNull);
    expect(provider.errorFor('Istanbul'), isNull);
  });

  test('can retry after an error', () async {
    final service = FakeWeatherService()
      ..failWith = WeatherService.failedMessage;
    final provider = WeatherProvider(service);

    await provider.load('Istanbul');
    expect(provider.errorFor('Istanbul'), WeatherService.failedMessage);

    service.failWith = null;
    await provider.load('Istanbul');

    expect(provider.errorFor('Istanbul'), isNull);
    expect(provider.weatherFor('Istanbul'), isNotNull);
  });
}
