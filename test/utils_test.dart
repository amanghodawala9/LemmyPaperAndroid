import 'package:flutter_test/flutter_test.dart';
import 'package:lemmy_paper/services/api_exception.dart';
import 'package:lemmy_paper/services/auth_service.dart';
import 'package:lemmy_paper/utils/format.dart';
import 'package:lemmy_paper/utils/instance_host.dart';
import 'package:lemmy_paper/utils/navigation.dart';
import 'package:lemmy_paper/widgets/paper_image.dart';
import 'package:lemmy_paper/widgets/paper_markdown.dart';

void main() {
  test('instance addresses are reduced to a host', () {
    expect(parseInstanceHost(' https://Lemmy.World/c/x '), 'lemmy.world');
    expect(parseInstanceHost('lemmy.ml/'), 'lemmy.ml');
    expect(parseInstanceHost('my.host:8443'), 'my.host:8443');
    for (final bad in [
      '',
      'lemmy',
      'http://lemmy.world',
      'ftp://lemmy.world',
      'user@lemmy.world',
      'a b.com',
    ]) {
      expect(
        () => parseInstanceHost(bad),
        throwsA(isA<ApiException>()),
        reason: bad,
      );
    }
  });

  test('version check accepts 0.19 and later', () {
    bool ok(String v) => SiteInfo(version: v).isSupported;
    expect(ok('0.19.22-8-g1bb0e7e6c'), isTrue);
    expect(ok('1.0.0'), isTrue);
    expect(ok('0.18.5'), isFalse);
    expect(ok('nightly'), isTrue);
  });

  test('numbers are shortened', () {
    expect(compactNumber(999), '999');
    expect(compactNumber(1000), '1k');
    expect(compactNumber(-1250), '-1.2k');
    expect(compactNumber(999999), '999k');
    expect(compactNumber(2500000), '2.5M');
  });

  test('relative times', () {
    final now = DateTime.utc(2026, 12, 29, 12);
    String ago(Duration d) => timeAgo(now.subtract(d), now: now);
    expect(ago(const Duration(seconds: 5)), 'now');
    expect(ago(const Duration(minutes: 5)), '5m');
    expect(ago(const Duration(hours: 5)), '5h');
    expect(ago(const Duration(days: 5)), '5d');
    expect(timeAgo(DateTime.utc(2025, 3, 15, 12), now: now), '15 Mar 2025');
  });

  test('excerpts drop Markdown', () {
    expect(
      excerpt('# Head\n\nSome **bold** [link](https://x.y) ![p](z)\n> quote'),
      'Head Some bold link quote',
    );
    expect(excerpt('word ' * 100, max: 20).length, lessThanOrEqualTo(21));
  });

  test('spoilers are split from the text around them', () {
    final parts = splitSpoilers(
      'before\n::: spoiler The end\nhidden *x*\n:::\nafter',
    );
    expect(parts.map((p) => p.spoilerTitle), [null, 'The end', null]);
    expect(parts[1].text.trim(), 'hidden *x*');
    // An unclosed block still hides its content.
    expect(splitSpoilers('::: spoiler A\nsecret').single.spoilerTitle, 'A');
    expect(splitSpoilers('plain').single.spoilerTitle, isNull);
  });

  test('Lemmy links open inside the app', () {
    expect(parseLemmyLink('/c/books')?.handle, 'books');
    expect(parseLemmyLink('/u/ann@a.test'), (
      community: false,
      handle: 'ann@a.test',
    ));
    expect(parseLemmyLink('https://a.test/c/books')?.handle, 'books@a.test');
    expect(parseLemmyLink('!books@a.test')?.community, isTrue);
    expect(parseLemmyLink('https://a.test/post/1'), isNull);
    expect(parseLemmyLink('javascript:alert(1)'), isNull);
  });

  test('only pict-rs pictures are resized', () {
    expect(
      thumbnailUrl('https://a.test/pictrs/image/x.png', 256),
      'https://a.test/pictrs/image/x.png?format=webp&thumbnail=256',
    );
    expect(thumbnailUrl('https://b.test/x.png', 256), 'https://b.test/x.png');
  });
}
