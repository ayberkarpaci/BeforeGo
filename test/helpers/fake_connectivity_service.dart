import 'dart:async';

import 'package:before_go/services/connectivity_service.dart';

/// A connection that tests switch on and off with [setOffline].
class FakeConnectivityService extends ConnectivityService {
  FakeConnectivityService({bool offline = false}) : isOfflineNow = offline;

  bool isOfflineNow;
  final _changes = StreamController<bool>.broadcast();

  void setOffline(bool offline) {
    isOfflineNow = offline;
    _changes.add(offline);
  }

  @override
  Future<bool> isOffline() async => isOfflineNow;

  @override
  Stream<bool> offlineChanges() => _changes.stream;
}
