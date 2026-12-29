import 'package:flutter_test/flutter_test.dart';
import 'package:lemmy_paper/models/account.dart';
import 'package:lemmy_paper/models/enums.dart';
import 'package:lemmy_paper/services/api_exception.dart';
import 'package:lemmy_paper/services/lemmy_api.dart';
import 'package:lemmy_paper/services/lemmy_client.dart';

import 'support/fake_server.dart';
import 'support/fixtures.dart' as fx;

void main() {
  late FakeServer server;
  late LemmyClient client;
  late LemmyApi api;

  void connect({String? jwt}) {
    client = LemmyClient(instance: fx.host, jwt: jwt, dio: server.dio());
    api = LemmyApi(Account(instance: fx.host, jwt: jwt), client);
  }

  setUp(() {
    server = FakeServer();
    connect(jwt: 'secret');
  });

  Matcher fails(ApiErrorKind kind, [String? text]) => throwsA(
    isA<ApiException>()
        .having((e) => e.kind, 'kind', kind)
        .having((e) => e.message, 'message', contains(text ?? '')),
  );

  test('the token goes to its own instance only', () async {
    server
      ..on('GET post', (_) => {'post_view': fx.post(1, 'Hi')})
      ..on('GET https://evil.test/x', (_) => <String, dynamic>{});
    await api.posts.get(1);
    await client.get('https://evil.test/x');
    expect(
      server.requests[0].uri.toString(),
      startsWith('https://${fx.host}/api/v3/post?'),
    );
    expect(server.requests[0].headers['Authorization'], 'Bearer secret');
    expect(server.requests[1].headers, isNot(contains('Authorization')));
  });

  test('guests send no token', () async {
    connect();
    server.on('GET post', (_) => {'post_view': fx.post(1, 'Hi')});
    await api.posts.get(1);
    expect(server.requests.single.headers, isNot(contains('Authorization')));
  });

  test('feed parameters and cursor', () async {
    server.on(
      'GET post/list',
      (_) => {
        'posts': [fx.post(1, 'a')],
        'next_page': 'Pabc',
      },
    );
    final page = await api.posts.list(
      listing: ListingType.local,
      sort: PostSort.topDay,
      cursor: 'Pxyz',
    );
    expect(page.next, 'Pabc');
    expect(server.requests.single.queryParameters, {
      'type_': 'Local',
      'sort': 'TopDay',
      'page_cursor': 'Pxyz',
      'limit': 20,
    });
  });

  test('an empty page ends the feed', () async {
    server.on('GET post/list', (_) => {'posts': <Object>[], 'next_page': 'P1'});
    final page = await api.posts.list(
      listing: ListingType.all,
      sort: PostSort.hot,
    );
    expect(page.next, isNull);
  });

  test('image upload targets pict-rs with the token', () async {
    server.on(
      'POST https://${fx.host}/pictrs/image',
      (_) => {
        'msg': 'ok',
        'files': [
          {'file': 'abc.png'},
        ],
      },
    );
    final url = await api.posts.uploadImage('pubspec.yaml', 'a.png');
    expect(url, 'https://${fx.host}/pictrs/image/abc.png');
    expect(server.requests.single.headers['Authorization'], 'Bearer secret');
  });

  group('errors', () {
    void answer(Object body, int status) =>
        server.on('GET post', (_) => Reply(body, status: status));

    test('known codes are explained', () async {
      answer({'error': 'couldnt_find_post'}, 404);
      await expectLater(
        api.posts.get(1),
        fails(ApiErrorKind.notFound, 'removed'),
      );
      answer({'error': 'rate_limit_error'}, 400);
      await expectLater(api.posts.get(1), fails(ApiErrorKind.rateLimited));
      answer({'error': 'some_new_code'}, 400);
      await expectLater(
        api.posts.get(1),
        fails(ApiErrorKind.rejected, 'some new code'),
      );
      answer('<html>', 502);
      await expectLater(api.posts.get(1), fails(ApiErrorKind.unreachable));
    });

    test(
      'a rejected token is an expired session, not a bad password',
      () async {
        answer({'error': 'incorrect_login'}, 401);
        await expectLater(
          api.posts.get(1),
          fails(ApiErrorKind.unauthorized, 'session'),
        );
      },
    );

    test('offline', () async {
      server.offline = true;
      await expectLater(
        api.posts.get(1),
        fails(ApiErrorKind.unreachable, 'connection'),
      );
    });

    test('a web page or a changed shape is not a crash', () async {
      answer('<html>hello</html>', 200);
      await expectLater(api.posts.get(1), fails(ApiErrorKind.malformed));
      answer({
        'post_view': {'post': <String, dynamic>{}},
      }, 200);
      await expectLater(api.posts.get(1), fails(ApiErrorKind.malformed));
    });

    test('unknown user and wrong password read the same', () async {
      connect();
      for (final code in ['incorrect_login', 'couldnt_find_person']) {
        server.on(
          'POST user/login',
          (_) => Reply({'error': code}, status: 401),
        );
        await expectLater(
          api.auth.login(usernameOrEmail: 'a', password: 'b'),
          fails(ApiErrorKind.rejected, 'Wrong username or password'),
        );
      }
    });
  });
}
