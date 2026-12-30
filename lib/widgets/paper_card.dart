import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// A paper cut-out: raised stock, hairline border, soft shadow.
class PaperCard extends StatelessWidget {
  const PaperCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.margin = EdgeInsets.zero,
    this.deckled = false,
    this.seed = 0,
    this.folded = false,
    this.flat = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;

  /// Tears the bottom edge instead of cutting it straight.
  final bool deckled;

  /// Varies the tear, so neighbouring cards do not match.
  final int seed;

  /// Turns down the top right corner, the way a reader marks a page to keep.
  /// Only deckled cards fold.
  final bool folded;

  /// Lies flush with the page instead of on top of it.
  final bool flat;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: folded && deckled ? 1 : 0),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220),
    curve: Curves.easeOutCubic,
    builder: (context, fold, _) => _card(context, fold),
  );

  Widget _card(BuildContext context, double fold) {
    final paper = context.paper;
    final side = BorderSide(color: paper.rule, width: 0.8);
    final ShapeBorder shape = deckled
        ? DeckledBorder(
            seed: seed,
            side: side,
            fold: fold,
            fibre: Color.lerp(paper.raised, paper.print, 0.35),
          )
        : RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.cornerRadius),
            side: side,
          );
    final content = Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        customBorder: shape,
        child: Padding(
          padding: deckled
              ? padding.add(const EdgeInsets.only(bottom: DeckledBorder.depth))
              : padding,
          child: child,
        ),
      ),
    );
    return Padding(
      padding: margin,
      child: DecoratedBox(
        decoration: AppTheme.cardDecoration(paper, shape: shape, flat: flat),
        child: CustomPaint(
          foregroundPainter: fold == 0
              ? null
              : _DogEarPainter(
                  fold,
                  Color.lerp(paper.sunken, paper.rule, 0.6)!,
                  paper.inkFaint,
                ),
          // Pictures that run to the edge must not cover the missing corner.
          child: ClipPath(
            clipper: ShapeBorderClipper(shape: shape),
            clipBehavior: fold == 0 ? Clip.none : Clip.antiAlias,
            child: content,
          ),
        ),
      ),
    );
  }
}

/// The turned-down corner itself: the back of the sheet, a shade darker.
class _DogEarPainter extends CustomPainter {
  _DogEarPainter(this.fold, this.back, this.crease);

  final double fold;
  final Color back;
  final Color crease;

  @override
  void paint(Canvas canvas, Size size) {
    final f = DeckledBorder.foldSize * fold;
    final flap = Path()
      ..moveTo(size.width - f, 0)
      ..lineTo(size.width - f, f - 2)
      ..quadraticBezierTo(size.width - f, f, size.width - f + 2, f)
      ..lineTo(size.width, f)
      ..close();
    canvas
      ..drawPath(flap, Paint()..color = back)
      ..drawPath(
        flap,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = crease.withValues(alpha: 0.7),
      );
  }

  @override
  bool shouldRepaint(_DogEarPainter old) =>
      old.fold != fold || old.back != back || old.crease != crease;
}

/// A rectangle whose bottom edge is irregular, like hand-torn paper. The
/// roughness comes from [seed], so a card looks the same on every rebuild.
class DeckledBorder extends ShapeBorder {
  const DeckledBorder({
    this.seed = 0,
    this.side = BorderSide.none,
    this.fold = 0,
    this.fibre,
  });

  static const double depth = 6;
  static const double foldSize = 22;
  static const double _step = 5;

  final int seed;
  final BorderSide side;

  /// How far the top right corner is turned down, from 0 to 1.
  final double fold;

  /// Colour of the bare core that shows along the tear.
  final Color? fibre;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  /// The tear, from right to left. A drifting depth keeps neighbouring points
  /// close, which looks torn. Independent points would look serrated.
  List<Offset> _tear(Rect rect, math.Random random) {
    var d = random.nextDouble() * depth;
    return [
      Offset(rect.right, rect.bottom - d),
      for (var x = rect.right - _step; x > rect.left; x -= _step)
        Offset(
          x + (random.nextDouble() - 0.5) * 2,
          rect.bottom -
              (d = (d + (random.nextDouble() - 0.5) * 4).clamp(0, depth)),
        ),
      Offset(rect.left, rect.bottom - d),
    ];
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    const r = Radius.circular(AppTheme.cornerRadius);
    final f = foldSize * fold;
    final path = Path()
      ..moveTo(rect.left, rect.top + r.y)
      ..arcToPoint(Offset(rect.left + r.x, rect.top), radius: r);
    if (f > r.x) {
      path
        ..lineTo(rect.right - f, rect.top)
        ..lineTo(rect.right, rect.top + f);
    } else {
      path
        ..lineTo(rect.right - r.x, rect.top)
        ..arcToPoint(Offset(rect.right, rect.top + r.y), radius: r);
    }
    for (final p in _tear(rect, math.Random(seed))) {
      path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect, textDirection: textDirection);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none) return;
    if (fibre case final fibre?) {
      // The printed face ends a little above the tear and leaves the core bare.
      final random = math.Random(seed);
      final tear = _tear(rect, random);
      final face = [
        for (final p in tear) p.translate(0, -1.5 - random.nextDouble() * 3),
      ];
      canvas
        ..drawPath(
          Path()..addPolygon([...tear, ...face.reversed], true),
          Paint()..color = fibre,
        )
        ..drawPath(
          Path()..addPolygon(face, false),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.7
            ..color = side.color.withValues(alpha: 0.75),
        );
    }
    canvas.drawPath(getOuterPath(rect), side.toPaint());
  }

  @override
  ShapeBorder scale(double t) =>
      DeckledBorder(seed: seed, side: side.scale(t), fold: fold, fibre: fibre);

  @override
  bool operator ==(Object other) =>
      other is DeckledBorder &&
      other.seed == seed &&
      other.side == side &&
      other.fold == fold &&
      other.fibre == fibre;

  @override
  int get hashCode => Object.hash(seed, side, fold, fibre);
}
