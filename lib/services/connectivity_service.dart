import 'package:connectivity_plus/connectivity_plus.dart';

/// Tells whether the phone has a network connection. Only this class uses
/// connectivity_plus; ConnectivityProvider calls it.
///
/// A connection only means Wi-Fi, mobile data or ethernet is on, not that
/// the internet really answers, so services still handle failed requests.
class ConnectivityService {
  ConnectivityService({Connectivity? connectivity}) : _override = connectivity;

  final Connectivity? _override;

  // Read lazily, so tests that extend this class never touch the plugin.
  Connectivity get _connectivity => _override ?? Connectivity();

  /// True when there is no Wi-Fi, mobile data, ethernet or VPN connection.
  static bool isOfflineFrom(List<ConnectivityResult> results) {
    return results.isEmpty ||
        results.every((r) => r == ConnectivityResult.none);
  }

  /// Whether the phone is offline right now.
  Future<bool> isOffline() async {
    return isOfflineFrom(await _connectivity.checkConnectivity());
  }

  /// Sends true when the connection is lost and false when it comes back.
  Stream<bool> offlineChanges() {
    return _connectivity.onConnectivityChanged.map(isOfflineFrom).distinct();
  }
}
