import 'package:shared_preferences/shared_preferences.dart';

/// The saved weather cities and the default city, stored on the device with
/// Shared Preferences so they stay after the app is closed. Only this class
/// touches Shared Preferences; SettingsProvider calls it.
class SettingsService {
  static const citiesKey = 'cities';
  static const defaultCityKey = 'default_city';

  /// Used the first time the app opens, before the user adds a city.
  static const List<String> initialCities = ['Istanbul'];

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  /// The saved cities in the order they were added. Never empty.
  Future<List<String>> loadCities() async {
    final cities = (await _prefs).getStringList(citiesKey);
    if (cities == null || cities.isEmpty) return List.of(initialCities);
    return cities;
  }

  /// The default city, or null if none was chosen yet.
  Future<String?> loadDefaultCity() async {
    return (await _prefs).getString(defaultCityKey);
  }

  Future<void> saveCities(List<String> cities) async {
    await (await _prefs).setStringList(citiesKey, cities);
  }

  Future<void> saveDefaultCity(String city) async {
    await (await _prefs).setString(defaultCityKey, city);
  }
}
