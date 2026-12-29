import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:lemmy_paper/models/json.dart';

class Reply {
  const Reply(this.body, {this.status = 200});
  final Object body;
  final int status;
}

/// Answers Dio requests from [routes], keyed "METHOD path" relative to
/// /api/v3/, and records them.
class FakeServer implements HttpClientAdapter {
  final routes = <String, Future<Reply> Function(RequestOptions)>{};
  final requests = <RequestOptions>[];
  bool offline = false;

  void on(String route, Object Function(RequestOptions) handler) =>
      routes[route] = (r) async {
        final result = handler(r);
        if (result is Future<Reply>) return result;
        return result is Reply ? result : Reply(result);
      };

  Iterable<RequestOptions> to(String path) =>
      requests.where((r) => r.path == path);

  Dio dio() => Dio()
    ..httpClientAdapter = this
    ..transformer = SyncTransformer();

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (offline) throw const SocketException('offline');
    final route = routes['${options.method} ${options.path}'];
    final reply = route == null
        ? Reply({'error': 'no_route_${options.path}'}, status: 404)
        : await route(options);
    final body = reply.body;
    return ResponseBody.fromString(
      body is String ? body : jsonEncode(body),
      reply.status,
      headers: {
        Headers.contentTypeHeader: [
          body is String ? 'text/html' : Headers.jsonContentType,
        ],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Json siteJson({String? user, String version = '0.19.22'}) => {
  'version': version,
  if (user != null)
    'my_user': {
      'local_user_view': {
        'person': {
          'id': 7,
          'name': user,
          'actor_id': 'https://paper.test/u/$user',
          'local': true,
        },
      },
    },
};
