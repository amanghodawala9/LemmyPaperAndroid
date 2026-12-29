import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lemmy_paper/models/comment.dart';
import 'package:lemmy_paper/models/comment_tree.dart';
import 'package:lemmy_paper/models/json.dart';
import 'package:lemmy_paper/models/post.dart';

import 'support/fixtures.dart' as fx;

CommentView c(int id, String path, {int children = 0}) =>
    CommentView.fromJson(fx.comment(id, path, 'text $id', children: children));

/// "id@depth" for comments, "+count under parent@depth" for gaps.
List<String> outline(List<ThreadRow> rows) => [
  for (final r in rows)
    switch (r) {
      CommentRow() => '${r.view.comment.id}@${r.depth}',
      MoreRepliesRow() => '+${r.count} under ${r.parentId}@${r.depth}',
    },
];

void main() {
  group('JSON', () {
    test('post survives a round trip through the cache format', () {
      final json = fx.post(
        1,
        'Hello',
        vote: -1,
        saved: true,
        extra: {'url': 'https://a.test/x.png', 'nsfw': true, 'body': 'b'},
      );
      final first = PostView.fromJson(json);
      final again = PostView.fromJson(
        jsonDecode(jsonEncode(first.toJson())) as Json,
      );
      expect(again.toJson(), first.toJson());
      expect(again.myVote, -1);
      expect(again.post.isImage, isTrue);
      expect(again.post.published, DateTime.utc(2026, 12, 29, 8));
    });

    test('comment survives a round trip', () {
      final first = c(5, '0.2.5', children: 3);
      final again = CommentView.fromJson(
        jsonDecode(jsonEncode(first.toJson())) as Json,
      );
      expect(again.toJson(), first.toJson());
      expect(again.comment.ancestors, [2]);
    });

    test('timestamps without a zone are read as UTC', () {
      expect(
        parseDate('2024-05-06T07:08:09'),
        DateTime.utc(2024, 5, 6, 7, 8, 9),
      );
      expect(parseDate(null), isNull);
    });

    test('a content type outranks the file extension', () {
      Json extra(String? type) => {
        'url': 'https://a.test/photo.jpg',
        'url_content_type': type,
      };
      PostView view(String? type) =>
          PostView.fromJson(fx.post(1, 't', extra: extra(type)));
      expect(view('text/html').post.isImage, isFalse);
      expect(view(null).post.isImage, isTrue);
    });
  });

  test('changing a vote moves the score by the difference', () {
    final up = PostView.fromJson(fx.post(1, 't', score: 10, vote: 1));
    expect(up.withVote(-1).score, 8);
    expect(up.withVote(0).score, 9);
  });

  group('thread', () {
    test('nests replies and keeps sibling order', () {
      final rows = buildThread([
        c(1, '0.1', children: 2),
        c(2, '0.2'),
        c(4, '0.1.4'),
        c(3, '0.1.3'),
      ]);
      expect(outline(rows), ['1@0', '4@1', '3@1', '2@0']);
    });

    test('collapsing hides the branch and counts it', () {
      final rows = buildThread(
        [c(1, '0.1', children: 2), c(2, '0.1.2', children: 1), c(3, '0.1.2.3')],
        collapsed: {1},
      );
      expect(outline(rows), ['1@0']);
      expect((rows.single as CommentRow).hiddenReplies, 2);
    });

    test('a gap is reported once, where the replies are missing', () {
      final rows = buildThread([
        c(1, '0.1', children: 6),
        c(2, '0.1.2', children: 5),
      ]);
      expect(outline(rows), ['1@0', '2@1', '+5 under 2@2']);
    });

    test('an exhausted branch does not offer more', () {
      final rows = buildThread([c(1, '0.1', children: 1)], exhausted: {1});
      expect(outline(rows), ['1@0']);
    });

    test('replies with a missing parent attach to the nearest ancestor', () {
      final rows = buildThread([c(1, '0.1', children: 1), c(9, '0.1.5.9')]);
      expect(outline(rows), ['1@0', '9@1']);
    });
  });
}
