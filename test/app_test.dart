import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lemmy_paper/models/account.dart';
import 'package:lemmy_paper/widgets/post_card.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_server.dart';
import 'support/fixtures.dart' as fx;
import 'support/harness.dart';

void main() {
  late FakeServer server;

  setUp(() {
    server = FakeServer()
      ..on(
        'GET site',
        (r) =>
            siteJson(user: r.headers['Authorization'] == null ? null : 'ada'),
      )
      ..on(
        'GET post/list',
        (r) => r.queryParameters['page_cursor'] == null
            ? {
                'posts': [
                  for (var i = 1; i <= 8; i++) fx.post(i, 'Story number $i'),
                ],
                'next_page': 'P2',
              }
            : {
                // Post 8 repeats, as ranked feeds do between pages.
                'posts': [
                  fx.post(8, 'Story number 8'),
                  fx.post(9, 'Story number 9'),
                ],
              },
      )
      ..on(
        'GET post',
        (r) => {
          'post_view': fx.post(
            r.queryParameters['id'] as int,
            'Story number ${r.queryParameters['id']}',
          ),
        },
      )
      ..on(
        'GET comment/list',
        (r) => {
          'comments': r.queryParameters['parent_id'] == null
              ? [
                  fx.comment(20, '0.20', 'Cover the roses', children: 3),
                  fx.comment(
                    21,
                    '0.20.21',
                    'With what?',
                    children: 1,
                    author: 'ada',
                  ),
                ]
              : [
                  fx.comment(20, '0.20', 'Cover the roses', children: 3),
                  fx.comment(23, '0.20.23', 'Straw works well'),
                ],
        },
      );
  });

  Finder upvote() => find.bySemanticsLabel('Upvote');

  group('signing in', () {
    testWidgets('stores the account and opens the feed', (tester) async {
      server.on('POST user/login', (_) => {'jwt': 'fresh'});
      final prefs = await pumpApp(tester, server, accounts: []);
      await tester.enterText(
        find.widgetWithText(TextField, 'Instance'),
        'https://${fx.host}/',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Username or email'),
        'ada@mail.test',
      );
      await tester.enterText(find.widgetWithText(TextField, 'Password'), 'pw');
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();

      expect(find.text('Story number 1'), findsOneWidget);
      final saved = jsonDecode(prefs.getString('accounts')!) as List;
      expect(
        saved.single['username'],
        'ada',
        reason: 'from the server, not the email',
      );
      expect(saved.single['jwt'], 'fresh');
      expect(
        server.to('post/list').first.headers['Authorization'],
        'Bearer fresh',
      );
    });

    testWidgets('asks for a two-factor code when the server wants one', (
      tester,
    ) async {
      server.on(
        'POST user/login',
        (r) => (r.data as Map)['totp_2fa_token'] == '123456'
            ? {'jwt': 'fresh'}
            : const Reply({'error': 'missing_totp_token'}, status: 400),
      );
      await pumpApp(tester, server, accounts: []);
      await tester.enterText(
        find.widgetWithText(TextField, 'Username or email'),
        'ada',
      );
      await tester.enterText(find.widgetWithText(TextField, 'Password'), 'pw');
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Two-factor code'),
        '123 456',
      );
      await tester.ensureVisible(find.text('Sign in'));
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      expect(find.text('Story number 1'), findsOneWidget);
    });

    testWidgets('refuses an instance that is too old', (tester) async {
      server.on('GET site', (_) => siteJson(version: '0.18.5'));
      await pumpApp(tester, server, accounts: []);
      await tester.tap(find.text('Read as a guest'));
      await tester.pumpAndSettle();
      expect(find.textContaining('needs 0.19'), findsOneWidget);
    });
  });

  group('feed', () {
    testWidgets('loads further pages without repeats', (tester) async {
      await pumpApp(tester, server);
      await tester.scrollUntilVisible(
        find.text('The end'),
        400,
        scrollable: find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(server.to('post/list').length, 2);
      expect(server.to('post/list').last.queryParameters['page_cursor'], 'P2');
      expect(find.text('Story number 8'), findsAtLeast(1));
      expect(find.widgetWithText(PostCard, 'Story number 8'), findsOneWidget);
      expect(find.text('Story number 9'), findsOneWidget);
    });

    testWidgets('changing the sort reloads and is remembered', (tester) async {
      final prefs = await pumpApp(tester, server);
      await tester.tap(find.text('Active'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Top today').last);
      await tester.pumpAndSettle();
      expect(server.to('post/list').last.queryParameters['sort'], 'TopDay');
      expect(prefs.getString('feed_sort'), 'topDay');
    });

    testWidgets('falls back to the saved copy when offline', (tester) async {
      final cache = MemoryCache();
      await pumpApp(tester, server, cache: cache);
      await tester.pumpWidget(const SizedBox());
      server.offline = true;
      await pumpApp(tester, server, cache: cache);
      expect(find.text('Story number 1'), findsOneWidget);
      expect(find.textContaining('Offline.'), findsOneWidget);
    });

    testWidgets('shows an error that can be retried', (tester) async {
      server.offline = true;
      await pumpApp(tester, server);
      expect(find.text('No delivery'), findsOneWidget);
      server.offline = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Story number 1'), findsOneWidget);
    });
  });

  group('voting', () {
    testWidgets('shows at once, then settles on the server count', (
      tester,
    ) async {
      final reply = Completer<Reply>();
      server.on('POST post/like', (_) => reply.future);
      await pumpApp(tester, server);
      await tester.tap(upvote().first);
      await tester.pumpAndSettle();
      expect(find.text('11'), findsOneWidget);
      reply.complete(
        Reply({'post_view': fx.post(1, 'Story number 1', score: 15, vote: 1)}),
      );
      await tester.pumpAndSettle();
      expect(find.text('15'), findsOneWidget);
      expect(server.to('post/like').single.data, {'post_id': 1, 'score': 1});
    });

    testWidgets('is undone when the server refuses', (tester) async {
      server.on(
        'POST post/like',
        (_) => const Reply({'error': 'site_ban'}, status: 400),
      );
      await pumpApp(tester, server);
      await tester.tap(upvote().first);
      await tester.pumpAndSettle();
      expect(find.text('11'), findsNothing);
      expect(find.textContaining('banned'), findsOneWidget);
    });

    testWidgets('a late reply does not overwrite a newer vote', (tester) async {
      final replies = <Completer<Reply>>[];
      server.on('POST post/like', (_) {
        replies.add(Completer());
        return replies.last.future;
      });
      await pumpApp(tester, server);
      await tester.tap(upvote().first);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Downvote').first);
      await tester.pumpAndSettle();
      expect(find.text('9'), findsOneWidget);
      replies[1].complete(
        Reply({'post_view': fx.post(1, 'Story number 1', score: 9, vote: -1)}),
      );
      await tester.pumpAndSettle();
      replies[0].complete(
        Reply({'post_view': fx.post(1, 'Story number 1', score: 11, vote: 1)}),
      );
      await tester.pumpAndSettle();
      expect(find.text('9'), findsOneWidget);
    });

    testWidgets('guests are asked to sign in', (tester) async {
      await pumpApp(tester, server, accounts: [guest]);
      await tester.tap(upvote().first);
      await tester.pumpAndSettle();
      expect(find.text('Sign in to vote.'), findsOneWidget);
      expect(server.to('post/like'), isEmpty);
    });
  });

  group('post page', () {
    testWidgets('shows the thread, folds it and fetches missing replies', (
      tester,
    ) async {
      await pumpApp(tester, server);
      await tester.tap(find.text('Story number 1'));
      await tester.pumpAndSettle();
      expect(find.text('Cover the roses'), findsOneWidget);
      expect(find.text('With what?'), findsOneWidget);
      expect(find.text('Author'), findsOneWidget);

      await tester.ensureVisible(find.text('Show 1 more reply').last);
      await tester.tap(find.text('Show 1 more reply').last);
      await tester.pumpAndSettle();
      expect(server.to('comment/list').last.queryParameters['parent_id'], 20);
      expect(find.text('Straw works well'), findsOneWidget);

      await tester.ensureVisible(find.text('bea').first);
      await tester.tapAt(
        tester.getTopRight(find.text('bea').first) + const Offset(120, 8),
      );
      await tester.pumpAndSettle();
      expect(find.text('With what?'), findsNothing);
      expect(find.text('+3 replies'), findsOneWidget);
    });

    testWidgets('a reply is posted and placed under its parent', (
      tester,
    ) async {
      server.on(
        'POST comment',
        (r) => {
          'comment_view': fx.comment(
            30,
            '0.20.30',
            (r.data as Map)['content'] as String,
            author: 'ada',
          ),
        },
      );
      await pumpApp(tester, server);
      await tester.tap(find.text('Story number 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reply').first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Fleece, then');
      await tester.pump();
      await tester.tap(find.text('Post reply'));
      await tester.pumpAndSettle();
      expect(server.to('comment').single.data, {
        'post_id': 1,
        'content': 'Fleece, then',
        'parent_id': 20,
      });
      expect(find.text('Fleece, then'), findsOneWidget);
      expect(find.text('5'), findsOneWidget, reason: 'comment count goes up');
    });

    testWidgets('an unsent draft is not lost by accident', (tester) async {
      await pumpApp(tester, server);
      await tester.tap(find.text('Story number 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add a comment'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Half a thought');
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Discard your draft?'), findsOneWidget);
      await tester.tap(find.text('Keep writing'));
      await tester.pumpAndSettle();
      expect(find.text('Half a thought'), findsOneWidget);
    });
  });

  testWidgets('writing a post checks the form, then opens the result', (
    tester,
  ) async {
    server
      ..on(
        'GET community/list',
        (_) => {
          'communities': [
            fx.communityView(3, 'gardening', subscribed: 'Subscribed'),
          ],
        },
      )
      ..on('POST post', (_) => {'post_view': fx.post(50, 'Frost tonight')});
    await pumpApp(tester, server);
    await tester.tap(find.byTooltip('Write a post'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Publish'));
    await tester.tap(find.text('Publish'));
    await tester.pumpAndSettle();
    expect(find.text('Choose where to post this.'), findsOneWidget);
    expect(find.textContaining('at least 3'), findsOneWidget);

    await tester.tap(find.text('Choose a community'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('gardening').first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Title'),
      'Frost tonight',
    );
    await tester.ensureVisible(find.text('Publish'));
    await tester.tap(find.text('Publish'));
    server.on('GET post', (_) => {'post_view': fx.post(50, 'Frost tonight')});
    await tester.pumpAndSettle();
    expect(server.requests.where((r) => r.method == 'POST').single.data, {
      'name': 'Frost tonight',
      'community_id': 3,
      'nsfw': false,
    });
    expect(find.text('Frost tonight'), findsOneWidget);
    expect(find.text('Letters'), findsOneWidget);
  });

  testWidgets('subscribing from the directory', (tester) async {
    server
      ..on(
        'GET community/list',
        (_) => {
          'communities': [fx.communityView(3, 'gardening')],
        },
      )
      ..on(
        'POST community/follow',
        (_) => {
          'community_view': fx.communityView(
            3,
            'gardening',
            subscribed: 'Subscribed',
          ),
        },
      );
    await pumpApp(tester, server);
    await tester.tap(find.text('Communities'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Subscribe'));
    await tester.pumpAndSettle();
    expect(server.to('community/follow').single.data, {
      'community_id': 3,
      'follow': true,
    });
    expect(
      find.descendant(
        of: find.byType(TabBarView),
        matching: find.text('Subscribed'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('search waits for a pause and covers all three kinds', (
    tester,
  ) async {
    server.on(
      'GET search',
      (r) => {
        'posts': [fx.post(1, 'Rose care')],
        'communities': [fx.communityView(4, 'roses')],
        'users': [
          {
            'person': fx.person(9, 'rosa'),
            'counts': {'post_count': 1, 'comment_count': 2},
          },
        ],
      },
    );
    await pumpApp(tester, server);
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'ro');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byType(TextField), 'rose');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(server.to('search').map((r) => r.queryParameters['q']), ['rose']);
    expect(find.text('Rose care'), findsOneWidget);
    await tester.tap(find.widgetWithText(Tab, 'Communities'));
    await tester.pumpAndSettle();
    expect(find.text('roses'), findsOneWidget);
    await tester.tap(find.text('People'));
    await tester.pumpAndSettle();
    expect(find.text('rosa'), findsOneWidget);
  });

  testWidgets('own profile has saved items', (tester) async {
    server.on(
      'GET user',
      (r) => {
        'person_view': {
          'person': fx.person(7, 'ada'),
          'counts': {'post_count': 1, 'comment_count': 1},
        },
        'posts': [
          fx.post(
            1,
            r.queryParameters['saved_only'] == true
                ? 'Kept for later'
                : 'By Ada',
          ),
        ],
        'comments': [fx.comment(20, '0.20', 'Cover the roses')],
      },
    );
    await pumpApp(tester, server);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('By Ada'), findsOneWidget);
    await tester.tap(find.text('Saved'));
    await tester.pumpAndSettle();
    expect(find.text('Kept for later'), findsOneWidget);
    expect(find.text('Cover the roses'), findsOneWidget);
  });

  testWidgets(
    'switching accounts reloads with the other token; signing out forgets',
    (tester) async {
      const bea = Account(instance: 'other.test', username: 'bea', jwt: 'beas');
      server
        ..on(
          'GET user',
          (_) => {
            'person_view': {'person': fx.person(7, 'ada')},
            'posts': <Object>[],
            'comments': <Object>[],
          },
        )
        ..on('POST user/logout', (_) => {'success': true});
      final cache = MemoryCache();
      final prefs = await pumpApp(
        tester,
        server,
        accounts: [ada, bea],
        cache: cache,
      );
      Future<void> openAccounts() async {
        await tester.tap(find.text('Profile'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Accounts and settings'));
        await tester.pumpAndSettle();
      }

      await openAccounts();
      await tester.tap(find.text('bea'));
      await tester.pumpAndSettle();
      expect(find.text('Story number 1'), findsOneWidget);
      expect(server.to('post/list').last.uri.host, 'other.test');
      expect(
        server.to('post/list').last.headers['Authorization'],
        'Bearer beas',
      );

      await openAccounts();
      await tester.tap(find.byTooltip('Sign out').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
      expect(
        server.to('user/logout').single.headers['Authorization'],
        'Bearer beas',
      );
      expect(prefs.getString('accounts'), isNot(contains('beas')));
      expect(cache.entries.keys.where((k) => k.startsWith('bea@')), isEmpty);
      expect(server.to('post/list').last.uri.host, fx.host);
    },
  );
}
