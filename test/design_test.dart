import 'package:flutter_test/flutter_test.dart';
import 'package:lemmy_paper/theme/paper_palette.dart';
import 'package:lemmy_paper/widgets/stamps.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_server.dart';
import 'support/fixtures.dart' as fx;
import 'support/harness.dart';

double contrast(Color a, Color b) {
  final (x, y) = (a.computeLuminance(), b.computeLuminance());
  return x > y ? (x + 0.05) / (y + 0.05) : (y + 0.05) / (x + 0.05);
}

void main() {
  for (final (name, p) in [
    ('fresh', PaperPalette.light),
    ('aged', PaperPalette.aged),
  ]) {
    test('every ink is readable on $name paper', () {
      final inks = [
        p.ink, p.inkSoft, p.inkFaint, p.sepia, p.stampRed, p.stampBlue, //
      ];
      for (final stock in [p.paper, p.raised, p.sunken]) {
        for (final ink in inks) {
          expect(
            contrast(ink, stock),
            greaterThanOrEqualTo(4.5),
            reason: '$ink on $stock',
          );
        }
      }
    });
  }

  FakeServer server() => FakeServer()
    ..on(
      'GET post/list',
      (_) => {
        'posts': [
          fx.post(
            1,
            'A long headline about frost arriving far too early this year',
            score: 12840,
            extra: {
              'body': 'The forecast had promised another mild week. ' * 5,
              'featured_community': true,
              'locked': false,
              'nsfw': true,
            },
          ),
          fx.post(2, 'Elsewhere', extra: {'url': 'https://example.org/a'}),
        ],
      },
    )
    ..on(
      'GET post',
      (_) => {
        'post_view': fx.post(
          1,
          'A long headline about frost arriving far too early this year',
          extra: {'body': 'The forecast had promised a mild week. ' * 5},
        ),
      },
    )
    ..on(
      'GET comment/list',
      (_) => {
        'comments': [fx.comment(20, '0.20', 'Cover the roses', author: 'ada')],
      },
    )
    ..on(
      'GET community/list',
      (_) => {
        'communities': [fx.communityView(3, 'a_rather_long_community_name')],
      },
    )
    ..on(
      'GET community',
      (_) => {'community_view': fx.communityView(3, 'gardening')},
    )
    ..on(
      'GET user',
      (_) => {
        'person_view': {'person': fx.person(7, 'ada')},
        'posts': <Object>[],
        'comments': <Object>[],
      },
    );

  // An overflow anywhere fails the test by itself.
  for (final (name, size, scale) in [
    ('a small phone', const Size(360, 640), 1.0),
    ('the largest text', const Size(360, 740), 2.0),
    ('landscape', const Size(800, 360), 1.0),
  ]) {
    testWidgets('screens fit $name', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpApp(tester, server(), size: size);
      await tester.tap(find.text('Communities'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('a_rather_long_community_name').first);
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Accounts and settings'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Front page'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('A long headline').first);
      await tester.pumpAndSettle();
      expect(find.text('Add a comment'), findsOneWidget);
      await tester.tap(find.text('Add a comment'));
      await tester.pumpAndSettle();
      expect(find.text('New comment'), findsOneWidget);
    });
  }

  testWidgets('tapping the open section scrolls to the top', (tester) async {
    await pumpApp(tester, server(), size: const Size(360, 500));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('The Lemmy Paper').hitTestable(), findsNothing);
    await tester.tap(find.text('Front page'));
    await tester.pumpAndSettle();
    expect(find.text('The Lemmy Paper').hitTestable(), findsOneWidget);
  });

  testWidgets('the compose button steps aside while reading', (tester) async {
    await pumpApp(tester, server(), size: const Size(360, 500));
    final button = find.byTooltip('Write a post');
    expect(button.hitTestable(), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(button, findsNothing);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 60));
    await tester.pumpAndSettle();
    expect(button.hitTestable(), findsOneWidget);

    // Jumping to the top by tapping the section brings it back as well.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(button, findsNothing);
    await tester.tap(find.text('Front page'));
    await tester.pumpAndSettle();
    expect(button.hitTestable(), findsOneWidget);
  });

  testWidgets('dense buttons answer to a full-size touch', (tester) async {
    await pumpApp(tester, server());
    await tester.tap(find.text('Communities'));
    await tester.pumpAndSettle();
    final target = find.ancestor(
      of: find.text('Subscribe').first,
      matching: find.byType(StampButton),
    );
    expect(tester.getSize(target.first).height, greaterThanOrEqualTo(48));
  });
}
