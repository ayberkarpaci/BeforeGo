import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:before_go/services/weather_service.dart';

const _place = {
  'results': [
    {'name': 'Istanbul', 'latitude': 41.01, 'longitude': 28.95},
  ],
};

const _forecast = {
  'daily': {
    'temperature_2m_max': [16.2],
    'temperature_2m_min': [9.1],
    'precipitation_probability_max': [70],
  },
};

/// Answers the geocoding and forecast URLs like Open-Meteo does.
MockClient _openMeteo({
  Object place = _place,
  Object forecast = _forecast,
  int forecastStatus = 200,
  List<Uri>? calls,
}) {
  return MockClient((request) async {
    calls?.add(request.url);
    if (request.url.host == 'geocoding-api.open-meteo.com') {
      return http.Response(jsonEncode(place), 200);
    }
    return http.Response(jsonEncode(forecast), forecastStatus);
  });
}

void main() {
  test('finds the city and reads today\'s forecast', () async {
    final calls = <Uri>[];
    final service = WeatherService(client: _openMeteo(calls: calls));

    final weather = await service.fetchToday('Istanbul');

    expect(weather.city, 'Istanbul');
    expect(weather.rainChance, 70);
    expect(weather.maxTemperature, 16.2);
    expect(weather.minTemperature, 9.1);
    expect(calls.first.queryParameters['name'], 'Istanbul');
    expect(calls.last.queryParameters['latitude'], '41.01');
    expect(calls.last.queryParameters['longitude'], '28.95');
  });

  test(
    'an unknown city gives "City not found" and skips the forecast',
    () async {
      final calls = <Uri>[];
      final service = WeatherService(
        client: _openMeteo(
          place: const {'generationtime_ms': 0.5},
          calls: calls,
        ),
      );

      await expectLater(
        service.fetchToday('Nowhereville'),
        throwsA(
          isA<WeatherException>().having(
            (e) => e.message,
            'message',
            WeatherService.notFoundMessage,
          ),
        ),
      );
      expect(calls, hasLength(1));
    },
  );

  test('a server error gives the connection message', () async {
    final service = WeatherService(client: _openMeteo(forecastStatus: 500));

    await expectLater(
      service.fetchToday('Istanbul'),
      throwsA(
        isA<WeatherException>().having(
          (e) => e.message,
          'message',
          WeatherService.failedMessage,
        ),
      ),
    );
  });

  test('no connection gives the connection message', () async {
    final service = WeatherService(
      client: MockClient((_) async => throw http.ClientException('offline')),
    );

    await expectLater(
      service.fetchToday('Istanbul'),
      throwsA(
        isA<WeatherException>().having(
          (e) => e.message,
          'message',
          WeatherService.failedMessage,
        ),
      ),
    );
  });

  test('a body that is not JSON gives the connection message', () async {
    final service = WeatherService(
      client: MockClient((_) async => http.Response('<html>busy</html>', 200)),
    );

    await expectLater(
      service.fetchToday('Istanbul'),
      throwsA(isA<WeatherException>()),
    );
  });

  test('a forecast without values still works with safe defaults', () async {
    final service = WeatherService(
      client: _openMeteo(forecast: const {'daily': {}}),
    );

    final weather = await service.fetchToday('Istanbul');

    expect(weather.rainChance, 0);
    expect(weather.maxTemperature, isNull);
  });
}
