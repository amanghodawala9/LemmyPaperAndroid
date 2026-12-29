import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// A photograph with a white border, held to the page by a strip of tape.
class PhotoPrint extends StatelessWidget {
  const PhotoPrint({super.key, required this.child, this.seed = 0});

  final Widget child;

  /// Decides which way the print leans.
  final int seed;

  @override
  Widget build(BuildContext context) {
    final paper = context.paper;
    final lean = seed.isEven ? 1 : -1;
    return Transform.rotate(
      angle: 0.008 * lean,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 6),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: paper.print,
              boxShadow: AppTheme.cardShadow(paper),
            ),
            child: child,
          ),
          Positioned(
            top: -4,
            child: Transform.rotate(
              angle: -0.05 * lean,
              child: CustomPaint(
                size: const Size(76, 21),
                painter: _TapePainter(paper.tape),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Masking tape: see-through, with ends cut by a serrated blade.
class _TapePainter extends CustomPainter {
  _TapePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const tooth = 3.0;
    final path = Path()..moveTo(tooth, 0);
    path.lineTo(size.width - tooth, 0);
    for (var y = 0.0; y < size.height; y += tooth * 2) {
      path
        ..lineTo(size.width, y + tooth)
        ..lineTo(size.width - tooth, y + tooth * 2);
    }
    path.lineTo(tooth, size.height);
    for (var y = size.height; y > 0; y -= tooth * 2) {
      path
        ..lineTo(0, y - tooth)
        ..lineTo(tooth, y - tooth * 2);
    }
    canvas.drawPath(path..close(), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_TapePainter old) => old.color != color;
}
