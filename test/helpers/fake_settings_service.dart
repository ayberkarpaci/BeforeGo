import 'package:before_go/services/settings_service.dart';

/// Saved cities kept in memory instead of Shared Preferences, so widget
/// tests can use SettingsProvider without the platform plugin.
class FakeSettingsService extends SettingsService {
  FakeSettingsService({
    List<String> cities = const ['Istanbul', 'Tekirdağ', 'Ankara'],
    this.defaultCity = 'Istanbul',
  }) : cities = List.of(cities);

  /// What is "on the device" right now.
  List<String> cities;
  String? defaultCity;
  int? lastTab;

  /// When set, loading fails with this error.
  Object? loadError;

  /// When set, saving fails with this error.
  Object? saveError;

  @override
  Future<List<String>> loadCities(String uid) async {
    if (loadError != null) throw loadError!;
    return List.of(cities);
  }

  @override
  Future<String?> loadDefaultCity(String uid) async => defaultCity;

  @override
  Future<void> saveCities(String uid, List<String> cities) async {
    if (saveError != null) throw saveError!;
    this.cities = List.of(cities);
  }

  @override
  Future<void> saveDefaultCity(String uid, String city) async {
    if (saveError != null) throw saveError!;
    defaultCity = city;
  }

  @override
  Future<int?> loadLastTab(String uid) async => lastTab;

  @override
  Future<void> saveLastTab(String uid, int tab) async => lastTab = tab;
}
