import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:before_go/services/connectivity_service.dart';

void main() {
  group('isOfflineFrom', () {
    test('no connection is offline', () {
      expect(
        ConnectivityService.isOfflineFrom([ConnectivityResult.none]),
        isTrue,
      );
    });

    test('an empty list is offline', () {
      expect(ConnectivityService.isOfflineFrom([]), isTrue);
    });

    test('Wi-Fi or mobile data is online', () {
      expect(
        ConnectivityService.isOfflineFrom([ConnectivityResult.wifi]),
        isFalse,
      );
      expect(
        ConnectivityService.isOfflineFrom([ConnectivityResult.mobile]),
        isFalse,
      );
    });

    test('any working connection in the list is online', () {
      expect(
        ConnectivityService.isOfflineFrom([
          ConnectivityResult.none,
          ConnectivityResult.ethernet,
        ]),
        isFalse,
      );
    });
  });
}
