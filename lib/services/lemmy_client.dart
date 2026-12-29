import 'package:dio/dio.dart';

import '../models/json.dart';
import 'api_exception.dart';

/// Adds the account's token, but only to requests for its own instance, so a
/// request to any other host cannot leak it.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this.host, this.jwt);

  final String host;
  final String? jwt;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (jwt != null &&
        options.uri.scheme == 'https' &&
        options.uri.host == host) {
      options.headers['Authorization'] = 'Bearer $jwt';
    }
    handler.next(options);
  }
}

/// Thin wrapper over Dio for one instance and one (optional) token. Paths are
/// relative to /api/v3/. Every failure surfaces as an [ApiException].
class LemmyClient {
  LemmyClient({required this.instance, this.jwt, Dio? dio})
    : _dio = dio ?? Dio() {
    _dio.options = BaseOptions(
      baseUrl: 'https://$instance/api/v3/',
      connectTimeout: const Duration(seconds: 10),
      sendTimeout: const Duration(seconds: 60),
      receiveTimeout: const Duration(seconds: 25),
      headers: {'Accept': 'application/json', 'User-Agent': 'LemmyPaper/1.0'},
    );
    _dio.interceptors.add(
      AuthInterceptor(Uri.parse('https://$instance').host, jwt),
    );
  }

  final String instance;
  final String? jwt;
  final Dio _dio;

  Future<Json> get(String path, [Json query = const {}]) =>
      _send('GET', path, query: query);

  Future<Json> post(String path, [Object? body]) =>
      _send('POST', path, body: body);

  Future<Json> put(String path, [Object? body]) =>
      _send('PUT', path, body: body);

  Future<Json> _send(
    String method,
    String path, {
    Json query = const {},
    Object? body,
  }) async {
    try {
      final response = await _dio.request<dynamic>(
        path,
        // Null means "not set", and the API rejects empty parameters.
        queryParameters: {
          for (final MapEntry(:key, :value) in query.entries) key: ?value,
        },
        data: body,
        options: Options(method: method),
      );
      final data = response.data;
      if (data is Json) return data;
      throw ApiException.malformed;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  void close() => _dio.close(force: true);
}

/// Runs [parse], turning a missing or mistyped field into an [ApiException].
T decode<T>(T Function() parse) {
  try {
    return parse();
  } on TypeError {
    throw ApiException.malformed;
  } on FormatException {
    throw ApiException.malformed;
  }
}
