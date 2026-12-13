import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:before_go/providers/settings_provider.dart';
import 'package:before_go/services/settings_service.dart';

/// Creates the provider like the app does and waits until it has read
/// Shared Preferences (the constructor starts loading).
Future<SettingsProvider> loadedProvider() async {
  final settings = SettingsProvider(SettingsService());
  while (!settings.isLoaded) {
    await Future<void>.delayed(Duration.zero);
  }
  return settings;
}

void main() {
  group('SettingsService', () {
    test('first open gives the initial city and no default', () async {
      SharedPreferences.setMockInitialValues({});
      final service = SettingsService();

      expect(await service.loadCities(), ['Istanbul']);
      expect(await service.loadDefaultCity(), isNull);
    });

    test('an empty saved list falls back to the initial city', () async {
      SharedPreferences.setMockInitialValues({SettingsService.citiesKey: <String>[]});

      expect(await SettingsService().loadCities(), ['Istanbul']);
    });

    test('reads cities and the default city saved earlier', () async {
      SharedPreferences.setMockInitialValues({
        SettingsService.citiesKey: ['Istanbul', 'Ankara'],
        SettingsService.defaultCityKey: 'Ankara',
      });
      final service = SettingsService();

      expect(await service.loadCities(), ['Istanbul', 'Ankara']);
      expect(await service.loadDefaultCity(), 'Ankara');
    });

    test('saves under the cities and default_city keys', () async {
      SharedPreferences.setMockInitialValues({});
      final service = SettingsService();

      await service.saveCities(['Istanbul', 'Tekirdağ', 'İzmir']);
      await service.saveDefaultCity('Tekirdağ');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('cities'), ['Istanbul', 'Tekirdağ', 'İzmir']);
      expect(prefs.getString('default_city'), 'Tekirdağ');
    });

    test('a new service reads what an earlier one saved', () async {
      SharedPreferences.setMockInitialValues({});
      await SettingsService().saveCities(['Ankara', 'Istanbul']);
      await SettingsService().saveDefaultCity('Istanbul');

      final reopened = SettingsService();
      expect(await reopened.loadCities(), ['Ankara', 'Istanbul']);
      expect(await reopened.loadDefaultCity(), 'Istanbul');
    });
  });

  group('SettingsProvider with Shared Preferences', () {
    test('changes are still there after the app is reopened', () async {
      SharedPreferences.setMockInitialValues({});
      final first = await loadedProvider();

      expect(await first.addCity('Ankara'), isNull);
      expect(await first.setDefaultCity('Ankara'), isNull);

      final reopened = await loadedProvider();
      expect(reopened.cities, ['Istanbul', 'Ankara']);
      expect(reopened.defaultCity, 'Ankara');
    });

    test('removing the default city saves the new default', () async {
      SharedPreferences.setMockInitialValues({
        SettingsService.citiesKey: ['Istanbul', 'Ankara'],
        SettingsService.defaultCityKey: 'Istanbul',
      });
      final settings = await loadedProvider();

      expect(await settings.removeCity('Istanbul'), isNull);

      final reopened = await loadedProvider();
      expect(reopened.cities, ['Ankara']);
      expect(reopened.defaultCity, 'Ankara');
    });

    test('a saved default that is no longer in the list is ignored', () async {
      SharedPreferences.setMockInitialValues({
        SettingsService.citiesKey: ['Istanbul', 'Ankara'],
        SettingsService.defaultCityKey: 'Tekirdağ',
      });
      final settings = await loadedProvider();

      expect(settings.defaultCity, 'Istanbul');
      expect(settings.error, isNull);
    });
  });
}
