import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:before_go/providers/settings_provider.dart';
import 'package:before_go/services/settings_service.dart';

/// Logs user u1 in like the app does and waits until the provider has read
/// Shared Preferences.
Future<SettingsProvider> loadedProvider() async {
  final settings = SettingsProvider(SettingsService())..setUser('u1');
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

      expect(await service.loadCities('u1'), ['Istanbul']);
      expect(await service.loadDefaultCity('u1'), isNull);
    });

    test('an empty saved list falls back to the initial city', () async {
      SharedPreferences.setMockInitialValues({SettingsService.citiesKey('u1'): <String>[]});

      expect(await SettingsService().loadCities('u1'), ['Istanbul']);
    });

    test('reads cities and the default city saved earlier', () async {
      SharedPreferences.setMockInitialValues({
        SettingsService.citiesKey('u1'): ['Istanbul', 'Ankara'],
        SettingsService.defaultCityKey('u1'): 'Ankara',
      });
      final service = SettingsService();

      expect(await service.loadCities('u1'), ['Istanbul', 'Ankara']);
      expect(await service.loadDefaultCity('u1'), 'Ankara');
    });

    test('saves under keys that belong to the user', () async {
      SharedPreferences.setMockInitialValues({});
      final service = SettingsService();

      await service.saveCities('u1', ['Istanbul', 'Tekirdağ', 'İzmir']);
      await service.saveDefaultCity('u1', 'Tekirdağ');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('cities_u1'), ['Istanbul', 'Tekirdağ', 'İzmir']);
      expect(prefs.getString('default_city_u1'), 'Tekirdağ');
    });

    test('a new service reads what an earlier one saved', () async {
      SharedPreferences.setMockInitialValues({});
      await SettingsService().saveCities('u1', ['Ankara', 'Istanbul']);
      await SettingsService().saveDefaultCity('u1', 'Istanbul');

      final reopened = SettingsService();
      expect(await reopened.loadCities('u1'), ['Ankara', 'Istanbul']);
      expect(await reopened.loadDefaultCity('u1'), 'Istanbul');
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
        SettingsService.citiesKey('u1'): ['Istanbul', 'Ankara'],
        SettingsService.defaultCityKey('u1'): 'Istanbul',
      });
      final settings = await loadedProvider();

      expect(await settings.removeCity('Istanbul'), isNull);

      final reopened = await loadedProvider();
      expect(reopened.cities, ['Ankara']);
      expect(reopened.defaultCity, 'Ankara');
    });

    test('a saved default that is no longer in the list is ignored', () async {
      SharedPreferences.setMockInitialValues({
        SettingsService.citiesKey('u1'): ['Istanbul', 'Ankara'],
        SettingsService.defaultCityKey('u1'): 'Tekirdağ',
      });
      final settings = await loadedProvider();

      expect(settings.defaultCity, 'Istanbul');
      expect(settings.error, isNull);
    });
  });
}
