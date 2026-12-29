import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// A sheet swinging in from the right along its left edge, with a shadow that
/// fades as it lands. The angle stays small so it reads as paper, not as a
/// 3D effect.
class PageTurnTransitionsBuilder extends PageTransitionsBuilder {
  const PageTurnTransitionsBuilder();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 340);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final turn = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return AnimatedBuilder(
      animation: turn,
      child: child,
      builder: (context, child) {
        final t = turn.value;
        if (t == 1) return child!;
        final width = MediaQuery.sizeOf(context).width;
        return Transform(
          alignment: Alignment.centerLeft,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0007) // perspective
            ..translateByDouble(width * (1 - t), 0, 0, 1)
            ..rotateY(-(1 - t) * math.pi / 9),
          child: DecoratedBox(
            decoration: BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.28 * (1 - t)),
                  blurRadius: 24,
                  offset: const Offset(-6, 0),
                ),
              ],
            ),
            child: child,
          ),
        );
      },
    );
  }
}
