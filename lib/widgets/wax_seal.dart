import 'dart:math' as math;

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// The compose button, pressed in sealing wax.
class ComposeButton extends StatelessWidget {
  const ComposeButton({super.key, required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    // Wax is the same red on any paper.
    const wax = PaperPalette.light;
    final onWax = wax.raised;
    return SizedBox.square(
      dimension: 66,
      child: FloatingActionButton(
        heroTag: null, // Several screens in the stack have one.
        tooltip: 'Write a post',
        onPressed: onPressed,
        backgroundColor: wax.stampRed,
        foregroundColor: onWax,
        elevation: 4,
        highlightElevation: 1,
        shape: const WaxSealBorder(),
        child: Container(
          width: 45,
          height: 45,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: onWax.withValues(alpha: 0.45)),
          ),
          child: const Icon(LucideIcons.feather, size: 22),
        ),
      ),
    );
  }
}

/// A circle whose edge has flowed unevenly.
class WaxSealBorder extends ShapeBorder {
  const WaxSealBorder();

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final radius = rect.shortestSide / 2;
    final path = Path();
    for (var i = 0; i <= 120; i++) {
      final a = i / 120 * math.pi * 2;
      final r =
          radius *
          (0.94 + 0.03 * math.cos(9 * a + 0.6) + 0.03 * math.sin(4 * a));
      final p = rect.center + Offset(math.cos(a), math.sin(a)) * r;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => this;
}
