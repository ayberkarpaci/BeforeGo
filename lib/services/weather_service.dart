import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/weather_info.dart';

/// Thrown when the forecast cannot be loaded. [message] is shown to the user.
class WeatherException implements Exception {
  const WeatherException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Gets today's forecast for a city from Open-Meteo (no API key needed).
/// First the city name is turned into coordinates with the geocoding API,
/// then the daily forecast is read for those coordinates. Only this class
/// uses package:http; WeatherProvider calls it.
class WeatherService {
  WeatherService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const timeout = Duration(seconds: 10);
  static const notFoundMessage = 'City not found';
  static const failedMessage =
      'Could not load the weather. Check your connection and try again';

  Future<WeatherInfo> fetchToday(String city) async {
    final geocoding = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
      'name': city,
      'count': '1',
      'language': 'en',
      'format': 'json',
    });
    final place = await _getJson(geocoding);
    final results = place['results'];
    if (results is! List || results.isEmpty || results.first is! Map) {
      throw const WeatherException(notFoundMessage);
    }
    final first = results.first as Map;
    final latitude = first['latitude'];
    final longitude = first['longitude'];
    if (latitude is! num || longitude is! num) {
      throw const WeatherException(notFoundMessage);
    }

    final forecast = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': '$latitude',
      'longitude': '$longitude',
      'timezone': 'auto',
      'forecast_days': '1',
      'daily':
          'temperature_2m_max,temperature_2m_min,precipitation_probability_max',
    });
    return WeatherInfo.fromJson(await _getJson(forecast), city);
  }

  Future<Map<String, dynamic>> _getJson(Uri url) async {
    final http.Response response;
    try {
      response = await _client.get(url).timeout(timeout);
    } on TimeoutException {
      throw const WeatherException(failedMessage);
    } on http.ClientException {
      throw const WeatherException(failedMessage);
    }
    if (response.statusCode != 200) {
      throw const WeatherException(failedMessage);
    }
    try {
      final body = jsonDecode(response.body);
      if (body is Map<String, dynamic>) return body;
    } on FormatException {
      // Falls through to the error below.
    }
    throw const WeatherException(failedMessage);
  }
}
