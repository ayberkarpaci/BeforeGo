import 'package:flutter/foundation.dart';

import '../services/settings_service.dart';

/// The signed-in user's weather cities and default city, shared by Settings,
/// Home and the checklist form. main.dart calls [setUser] whenever the user
/// changes, and that user's cities are then loaded from the device.
///
/// Write methods return null on success, or a message to show in a SnackBar.
/// The screen updates right away; if saving fails the change is undone.
class SettingsProvider extends ChangeNotifier {
  SettingsProvider(this._service);

  final SettingsService _service;

  String? _uid;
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

  /// Loads [uid]'s cities, or goes back to the initial city after logout.
  void setUser(String? uid) {
    if (uid == _uid) return;
    _uid = uid;
    load();
  }

  Future<void> load() async {
    _cities = List.of(SettingsService.initialCities);
    _defaultCity = _cities.first;
    _isLoaded = false;
    _error = null;
    notifyListeners();

    final uid = _uid;
    if (uid == null) return;
    try {
      final cities = await _service.loadCities(uid);
      final saved = await _service.loadDefaultCity(uid);
      // Another user may have logged in while this one was loading.
      if (uid != _uid) return;
      _cities = cities;
      // A default that was removed or never chosen falls back to the first city.
      _defaultCity = saved != null && cities.contains(saved) ? saved : cities.first;
    } catch (_) {
      if (uid != _uid) return;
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
    final uid = _uid;
    if (uid == null) return 'Please log in again.';
    final oldCities = _cities;
    final oldDefault = _defaultCity;
    change();
    // Kept here so a log out during the save cannot mix up two users.
    final newCities = _cities;
    final newDefault = _defaultCity;
    notifyListeners();
    try {
      await _service.saveCities(uid, newCities);
      await _service.saveDefaultCity(uid, newDefault);
      return null;
    } catch (_) {
      if (uid != _uid) return null;
      _cities = oldCities;
      _defaultCity = oldDefault;
      notifyListeners();
      return 'Could not save your cities. Please try again.';
    }
  }
}
