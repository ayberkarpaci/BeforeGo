import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:before_go/models/weather_info.dart';
import 'package:before_go/providers/weather_provider.dart';
import 'package:before_go/services/weather_service.dart';
import 'package:before_go/utils/app_theme.dart';
import 'package:before_go/widgets/weather_banner.dart';

import 'helpers/fake_weather_cache_service.dart';
import 'helpers/fake_weather_service.dart';

/// Waits until [answer] completes, so the loading state can be seen.
class _SlowWeatherService extends WeatherService {
  final answer = Completer<WeatherInfo>();

  @override
  Future<WeatherInfo> fetchToday(String city) => answer.future;
}

Widget _wrap(WeatherService service, String city) {
  return ChangeNotifierProvider(
    create: (_) => WeatherProvider(service, cache: FakeWeatherCacheService()),
    child: MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: CityWeatherBanner(city: city)),
    ),
  );
}

void main() {
  testWidgets('shows loading, then the forecast', (tester) async {
    final service = _SlowWeatherService();
    await tester.pumpWidget(_wrap(service, 'Istanbul'));
    await tester.pump();

    expect(find.text('Loading weather for Istanbul...'), findsOneWidget);

    service.answer.complete(sampleWeather['Istanbul']);
    await tester.pumpAndSettle();

    expect(find.text('Istanbul today: rain 70%'), findsOneWidget);
    expect(find.text('Take: Umbrella'), findsOneWidget);
  });

  testWidgets('shows the error and loads again with Retry', (tester) async {
    final service = FakeWeatherService()
      ..failWith = WeatherService.failedMessage;
    await tester.pumpWidget(_wrap(service, 'Istanbul'));
    await tester.pumpAndSettle();

    expect(
      find.text('Istanbul: ${WeatherService.failedMessage}'),
      findsOneWidget,
    );

    service.failWith = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Istanbul today: rain 70%'), findsOneWidget);
  });

  testWidgets('an unknown city says it was not found', (tester) async {
    await tester.pumpWidget(_wrap(FakeWeatherService(), 'Nowhereville'));
    await tester.pumpAndSettle();

    expect(
      find.text('Nowhereville: ${WeatherService.notFoundMessage}'),
      findsOneWidget,
    );
  });
}
