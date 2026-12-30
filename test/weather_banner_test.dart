import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:before_go/models/weather_info.dart';
import 'package:before_go/providers/weather_provider.dart';
import 'package:before_go/services/weather_cache_service.dart';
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

Widget _wrap(
  WeatherService service,
  String city, {
  FakeWeatherCacheService? cache,
}) {
  return ChangeNotifierProvider(
    create: (_) =>
        WeatherProvider(service, cache: cache ?? FakeWeatherCacheService()),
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

  testWidgets('offline, shows the saved forecast with its time', (
    tester,
  ) async {
    final now = DateTime.now();
    final saved = DateTime(now.year, now.month, now.day, 9, 5);
    final service = FakeWeatherService()
      ..failWith = WeatherService.failedMessage;
    final cache = FakeWeatherCacheService({
      'Istanbul': SavedWeather(sampleWeather['Istanbul']!, saved),
    });

    await tester.pumpWidget(_wrap(service, 'Istanbul', cache: cache));
    await tester.pumpAndSettle();

    expect(find.text('Istanbul today: rain 70%'), findsOneWidget);
    expect(find.text('Updated 09:05'), findsOneWidget);
    expect(find.text('Retry'), findsNothing);
  });

  test('the update time names the day when it is not today', () {
    final now = DateTime(2026, 12, 28, 18);

    expect(
      WeatherBanner.updatedLabel(DateTime(2026, 12, 28, 14, 30), now: now),
      'Updated 14:30',
    );
    expect(
      WeatherBanner.updatedLabel(DateTime(2026, 12, 27, 8, 0), now: now),
      'Updated 27 Dec 08:00',
    );
  });

  testWidgets('coming back to the app loads a stale forecast again', (
    tester,
  ) async {
    var now = DateTime(2026, 12, 29, 23, 50);
    final service = FakeWeatherService();
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => WeatherProvider(
          service,
          cache: FakeWeatherCacheService(),
          now: () => now,
        ),
        child: MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(body: CityWeatherBanner(city: 'Istanbul')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(service.calls, 1);

    now = DateTime(2026, 12, 30, 8, 0);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(service.calls, 2);
  });
}
