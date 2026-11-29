import 'package:flutter_test/flutter_test.dart';

import 'package:before_go/models/app_user.dart';

void main() {
  test('toMap and fromMap keep every field', () {
    const user = AppUser(id: 'u1', email: 'ayse@example.com', displayName: 'Ayse');

    final copy = AppUser.fromMap(user.toMap());

    expect(copy.id, 'u1');
    expect(copy.email, 'ayse@example.com');
    expect(copy.displayName, 'Ayse');
  });

  test('missing fields become empty strings', () {
    final user = AppUser.fromMap({'id': 'u1'});

    expect(user.id, 'u1');
    expect(user.email, '');
    expect(user.displayName, '');
  });

  test('null and wrongly typed fields do not crash', () {
    final user = AppUser.fromMap({'id': 42, 'email': null});

    expect(user.id, '');
    expect(user.email, '');
  });
}
