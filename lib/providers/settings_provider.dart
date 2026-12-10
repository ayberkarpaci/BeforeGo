import 'package:flutter/foundation.dart';

import '../services/settings_service.dart';

/// Saved weather cities and the default city, shared by Settings, Home and
/// the checklist form. Loaded from the device when the provider is created.
///
/// Write methods return null on success, or a message to show in a SnackBar.
/// The screen updates right away; if saving fails the change is undone.
class SettingsProvider extends ChangeNotifier {
  SettingsProvider(this._service) {
    load();
  }

  final SettingsService _service;

  List<String> _cities = List.of(SettingsService.initialCities);
  String _defaultCity = SettingsService.initialCities.first;
  bool _isLoaded = false;
  String? _error;

  List<String> get cities => List.unmodifiable(_cities);
  String get defaultCity => _defaultCity;
  bool get isLoaded => _isLoaded;

  /// Set when the saved cities could not be read; the initial city is used.
  String? get error => _error;

  bool hasCity(String name) {
    final lower = name.trim().toLowerCase();
    return _cities.any((city) => city.toLowerCase() == lower);
  }

  Future<void> load() async {
    _isLoaded = false;
    _error = null;
    notifyListeners();
    try {
      final cities = await _service.loadCities();
      final saved = await _service.loadDefaultCity();
      _cities = cities;
      // A default that was removed or never chosen falls back to the first city.
      _defaultCity = saved != null && cities.contains(saved) ? saved : cities.first;
    } catch (_) {
      _cities = List.of(SettingsService.initialCities);
      _defaultCity = _cities.first;
      _error = 'Could not load your saved cities.';
    }
    _isLoaded = true;
    notifyListeners();
  }

  Future<String?> addCity(String name) async {
    final city = name.trim();
    if (city.isEmpty) return 'Please enter a city name';
    if (hasCity(city)) return 'This city is already saved';

    return _change(() => _cities = [..._cities, city]);
  }

  Future<String?> removeCity(String city) async {
    if (_cities.length == 1) return 'Keep at least one city for the weather tip.';

    return _change(() {
      _cities = _cities.where((c) => c != city).toList();
      if (_defaultCity == city) _defaultCity = _cities.first;
    });
  }

  Future<String?> setDefaultCity(String city) async {
    if (city == _defaultCity) return null;
    return _change(() => _defaultCity = city);
  }

  /// Applies [change], saves both values and puts the old ones back if the
  /// save fails.
  Future<String?> _change(VoidCallback change) async {
    final oldCities = _cities;
    final oldDefault = _defaultCity;
    change();
    notifyListeners();
    try {
      await _service.saveCities(_cities);
      await _service.saveDefaultCity(_defaultCity);
      return null;
    } catch (_) {
      _cities = oldCities;
      _defaultCity = oldDefault;
      notifyListeners();
      return 'Could not save your cities. Please try again.';
    }
  }
}
