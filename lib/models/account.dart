import 'json.dart';

/// A signed-in user, or a guest reading one instance ([jwt] is null).
class Account {
  const Account({required this.instance, this.username, this.jwt, this.avatar});

  factory Account.fromJson(Json j) => Account(
    instance: j['instance'] as String,
    username: j['username'] as String?,
    jwt: j['jwt'] as String?,
    avatar: j['avatar'] as String?,
  );

  /// Bare host, e.g. "lemmy.world".
  final String instance;
  final String? username;
  final String? jwt;
  final String? avatar;

  bool get isLoggedIn => jwt != null;

  String get id => '${username ?? ''}@$instance';

  String get label => username == null ? 'Guest' : '$username@$instance';

  Json toJson() => {
    'instance': instance,
    'username': username,
    'jwt': jwt,
    'avatar': avatar,
  };

  // Value equality keeps the API client alive when an account list is rewritten
  // without changing the active account.
  @override
  bool operator ==(Object other) =>
      other is Account &&
      other.id == id &&
      other.jwt == jwt &&
      other.avatar == avatar;

  @override
  int get hashCode => Object.hash(id, jwt, avatar);
}
