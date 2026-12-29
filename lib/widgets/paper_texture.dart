import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Paints the page colour behind [child] and a fine grain over it, so cards,
/// text and pictures all look printed on the same stock.
class PaperTexture extends StatefulWidget {
  const PaperTexture({super.key, required this.child, this.color});

  final Widget child;

  /// Defaults to the palette's page colour.
  final Color? color;

  /// Generates the shared grain tile. Awaited in main() so the first frame is
  /// already textured; widgets built earlier pick it up when it lands.
  static Future<void> warmUp() => _Grain.load();

  @override
  State<PaperTexture> createState() => _PaperTextureState();
}

class _PaperTextureState extends State<PaperTexture> {
  @override
  void initState() {
    super.initState();
    if (_Grain.tile == null) {
      unawaited(
        _Grain.load().then((_) {
          if (mounted) setState(() {});
        }),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final paper = context.paper;
    final tile = _Grain.tile;
    return ColoredBox(
      color: widget.color ?? paper.paper,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          widget.child,
          if (tile != null)
            Positioned.fill(
              // Its own layer: scrolling content never re-records the grain.
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(painter: _GrainPainter(tile, paper.grain)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// One tile of noise, generated once per run rather than shipped as an asset.
abstract final class _Grain {
  static const size = 256;
  static ui.Image? tile;
  static Future<void>? _loading;

  static Future<void> load() => _loading ??= _generate();

  static Future<void> _generate() async {
    final random = math.Random(1450);
    final pixels = Uint8List(size * size * 4);

    // Dark specks and light specks, premultiplied RGBA.
    void speck(int x, int y, bool dark, int alpha) {
      final i = ((y % size) * size + (x % size)) * 4;
      final value = dark ? 0 : alpha;
      pixels[i] = pixels[i + 1] = pixels[i + 2] = value;
      pixels[i + 3] = alpha;
    }

    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        // Squaring keeps most pixels nearly clear, with a few visible flecks.
        final n = random.nextDouble();
        speck(x, y, random.nextBool(), (n * n * 26).round());
      }
    }
    // Short curved fibres, as in uncoated stock. Wrapped, so the tile repeats.
    for (var f = 0; f < 46; f++) {
      var x = random.nextDouble() * size;
      var y = random.nextDouble() * size;
      var angle = random.nextDouble() * math.pi * 2;
      final dark = random.nextInt(3) != 0;
      final length = 8 + random.nextInt(18);
      for (var s = 0; s < length; s++) {
        speck(x.floor(), y.floor(), dark, 24);
        angle += (random.nextDouble() - 0.5) * 0.35;
        x += math.cos(angle);
        y += math.sin(angle);
      }
    }

    final done = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      pixels,
      size,
      size,
      ui.PixelFormat.rgba8888,
      done.complete,
    );
    tile = await done.future;
  }
}

class _GrainPainter extends CustomPainter {
  _GrainPainter(this.tile, this.strength);

  final ui.Image tile;
  final double strength;

  @override
  void paint(Canvas canvas, Size size) {
    // Half scale: a fleck covers about one physical pixel on a 2x screen.
    final matrix = Matrix4.diagonal3Values(0.5, 0.5, 1).storage;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..color = Color.fromRGBO(0, 0, 0, strength)
        ..shader = ImageShader(
          tile,
          TileMode.repeated,
          TileMode.repeated,
          matrix,
        ),
    );
  }

  @override
  bool shouldRepaint(_GrainPainter old) =>
      old.tile != tile || old.strength != strength;
}
