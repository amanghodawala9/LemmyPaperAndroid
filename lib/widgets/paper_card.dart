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
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;

  /// Tears the bottom edge instead of cutting it straight.
  final bool deckled;

  /// Varies the tear, so neighbouring cards do not match.
  final int seed;

  @override
  Widget build(BuildContext context) {
    final paper = context.paper;
    final side = BorderSide(color: paper.rule, width: 0.8);
    final ShapeBorder shape = deckled
        ? DeckledBorder(seed: seed, side: side)
        : RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.cornerRadius),
            side: side,
          );
    return Padding(
      padding: margin,
      child: DecoratedBox(
        decoration: AppTheme.cardDecoration(paper, shape: shape),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            customBorder: shape,
            child: Padding(
              padding: deckled
                  ? padding.add(
                      const EdgeInsets.only(bottom: DeckledBorder.depth),
                    )
                  : padding,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// A rectangle whose bottom edge is irregular, like hand-torn paper. The
/// roughness comes from [seed], so a card looks the same on every rebuild.
class DeckledBorder extends ShapeBorder {
  const DeckledBorder({this.seed = 0, this.side = BorderSide.none});

  static const double depth = 4;
  static const double _step = 5;

  final int seed;
  final BorderSide side;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    const r = Radius.circular(AppTheme.cornerRadius);
    final random = math.Random(seed);
    final path = Path()
      ..moveTo(rect.left, rect.top + r.y)
      ..arcToPoint(Offset(rect.left + r.x, rect.top), radius: r)
      ..lineTo(rect.right - r.x, rect.top)
      ..arcToPoint(Offset(rect.right, rect.top + r.y), radius: r);

    // Walk back along the bottom with a drifting depth: neighbouring points
    // stay close, which looks torn. Independent points would look serrated.
    var d = random.nextDouble() * depth;
    path.lineTo(rect.right, rect.bottom - d);
    for (var x = rect.right - _step; x > rect.left; x -= _step) {
      d = (d + (random.nextDouble() - 0.5) * depth).clamp(0, depth);
      path.lineTo(x + (random.nextDouble() - 0.5) * 2, rect.bottom - d);
    }
    return path
      ..lineTo(rect.left, rect.bottom - d)
      ..close();
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect, textDirection: textDirection);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none) return;
    canvas.drawPath(getOuterPath(rect), side.toPaint());
  }

  @override
  ShapeBorder scale(double t) => DeckledBorder(seed: seed, side: side.scale(t));

  @override
  bool operator ==(Object other) =>
      other is DeckledBorder && other.seed == seed && other.side == side;

  @override
  int get hashCode => Object.hash(seed, side);
}
