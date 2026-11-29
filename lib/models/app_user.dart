/// The signed-in user. [id] is used to link stored data to its owner.
class AppUser {
  final String id;
  final String email;
  final String displayName;

  const AppUser({
    required this.id,
    required this.email,
    this.displayName = '',
  });

  /// Missing or wrongly typed fields become empty strings instead of crashing.
  factory AppUser.fromMap(Map<String, dynamic> map) {
    String read(String key) {
      final value = map[key];
      return value is String ? value : '';
    }

    return AppUser(
      id: read('id'),
      email: read('email'),
      displayName: read('displayName'),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'email': email,
      'displayName': displayName,
    };
  }
}
