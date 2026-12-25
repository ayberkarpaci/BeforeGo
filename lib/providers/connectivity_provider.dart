import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/connectivity_service.dart';

/// Whether the phone is offline, for the offline banner and for refreshing
/// data when the connection comes back. Starts as online, so the banner does
/// not flash while the first check runs.
class ConnectivityProvider extends ChangeNotifier {
  ConnectivityProvider(this._service) {
    _subscription = _service.offlineChanges().listen(_set, onError: (_) {});
    _service.isOffline().then(_set, onError: (_) {});
  }

  final ConnectivityService _service;
  StreamSubscription<bool>? _subscription;
  bool _isOffline = false;

  bool get isOffline => _isOffline;

  void _set(bool offline) {
    if (offline == _isOffline) return;
    _isOffline = offline;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
