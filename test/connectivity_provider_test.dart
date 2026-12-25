import 'package:flutter_test/flutter_test.dart';

import 'package:before_go/providers/connectivity_provider.dart';

import 'helpers/fake_connectivity_service.dart';

void main() {
  test('reads the connection when it starts', () async {
    final provider = ConnectivityProvider(
      FakeConnectivityService(offline: true),
    );
    await Future<void>.delayed(Duration.zero);

    expect(provider.isOffline, isTrue);
  });

  test('follows the connection going away and coming back', () async {
    final service = FakeConnectivityService();
    final provider = ConnectivityProvider(service);
    var notified = 0;
    provider.addListener(() => notified++);

    service.setOffline(true);
    await Future<void>.delayed(Duration.zero);
    expect(provider.isOffline, isTrue);

    service.setOffline(false);
    await Future<void>.delayed(Duration.zero);
    expect(provider.isOffline, isFalse);
    expect(notified, 2);
  });
}
