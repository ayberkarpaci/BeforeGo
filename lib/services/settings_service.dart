import 'package:shared_preferences/shared_preferences.dart';

/// A user's saved weather cities, default city and last open tab, stored on the device with
/// Shared Preferences so they stay after the app is closed. The keys end with
/// the user's id, so two users on the same phone do not see each other's
/// data. SettingsProvider calls this class.
class SettingsService {
  static String citiesKey(String uid) => 'cities_$uid';
  static String defaultCityKey(String uid) => 'default_city_$uid';
  static String lastTabKey(String uid) => 'last_tab_$uid';

  /// Used for a new user, before they add a city.
  static const List<String> initialCities = ['Istanbul'];

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  /// The saved cities in the order they were added. Never empty.
  Future<List<String>> loadCities(String uid) async {
    final cities = (await _prefs).getStringList(citiesKey(uid));
    if (cities == null || cities.isEmpty) return List.of(initialCities);
    return cities;
  }

  /// The default city, or null if none was chosen yet.
  Future<String?> loadDefaultCity(String uid) async {
    return (await _prefs).getString(defaultCityKey(uid));
  }

  Future<void> saveCities(String uid, List<String> cities) async {
    await (await _prefs).setStringList(citiesKey(uid), cities);
  }

  Future<void> saveDefaultCity(String uid, String city) async {
    await (await _prefs).setString(defaultCityKey(uid), city);
  }

  /// The tab that was open last, or null if nothing usable was saved.
  Future<int?> loadLastTab(String uid) async {
    final tab = (await _prefs).get(lastTabKey(uid));
    return tab is int ? tab : null;
  }

  Future<void> saveLastTab(String uid, int tab) async {
    await (await _prefs).setInt(lastTabKey(uid), tab);
  }
}
