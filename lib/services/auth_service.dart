import '../models/json.dart';
import '../models/person.dart';
import 'api_exception.dart';
import 'lemmy_client.dart';

class SiteInfo {
  const SiteInfo({required this.version, this.me});

  final String version;

  /// The signed-in user, or null for guests and expired tokens.
  final Person? me;

  /// v3 with bearer tokens and cursor paging arrived in 0.19.
  bool get isSupported {
    final parts = version.split(RegExp(r'[.\-+]')).map(int.tryParse).toList();
    final major = parts.isEmpty ? null : parts[0];
    final minor = parts.length < 2 ? null : parts[1];
    if (major == null || minor == null) return true; // custom build: try it
    return major > 0 || minor >= 19;
  }
}

class AuthService {
  const AuthService(this._client);
  final LemmyClient _client;

  /// Returns the session token.
  Future<String> login({
    required String usernameOrEmail,
    required String password,
    String? totp,
  }) async {
    final Json json;
    try {
      json = await _client.post('user/login', {
        'username_or_email': usernameOrEmail,
        'password': password,
        'totp_2fa_token': ?totp,
      });
    } on ApiException catch (e) {
      // Lemmy says "not found" for unknown users. Do not reveal which it was.
      if (e.code == 'couldnt_find_that_username_or_email' ||
          e.code == 'couldnt_find_person') {
        throw const ApiException(
          ApiErrorKind.rejected,
          'Wrong username or password.',
          code: 'incorrect_login',
        );
      }
      rethrow;
    }
    final jwt = json['jwt'];
    if (jwt is String && jwt.isNotEmpty) return jwt;
    throw ApiException(
      ApiErrorKind.rejected,
      json['verify_email_sent'] == true
          ? 'Verify your email address before signing in.'
          : 'Your registration is still waiting for approval.',
    );
  }

  Future<SiteInfo> site() async {
    final json = await _client.get('site');
    return decode(() {
      final user = json['my_user']?['local_user_view']?['person'] as Json?;
      return SiteInfo(
        version: json['version'] as String,
        me: user == null ? null : Person.fromJson(user),
      );
    });
  }

  /// Revokes the token on the server.
  Future<void> logout() => _client.post('user/logout');
}
