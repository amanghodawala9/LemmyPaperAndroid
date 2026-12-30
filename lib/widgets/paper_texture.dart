import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Paints the page colour behind [child] and a fine grain over it, with the
/// faint clouding of uneven pulp, so cards,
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
    final pulp = _Grain.pulp;
    return ColoredBox(
      color: widget.color ?? paper.paper,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          widget.child,
          if (tile != null && pulp != null)
            Positioned.fill(
              // Its own layer: scrolling content never re-records the grain.
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _GrainPainter(tile, pulp, paper.grain),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Tiles of noise, generated once per run rather than shipped as an asset.
abstract final class _Grain {
  static const size = 256;
  static ui.Image? tile;

  /// Low, soft noise, drawn much larger than [tile].
  static ui.Image? pulp;
  static const pulpSize = 64;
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

    pulp = await _decode(_clouds(random), pulpSize);
    tile = await _decode(pixels, size);
  }

  /// White noise, blurred until only soft patches are left. Wraps like the
  /// grain does.
  static Uint8List _clouds(math.Random random) {
    const n = pulpSize;
    var field = List.generate(n * n, (_) => random.nextDouble() - 0.5);
    for (var pass = 0; pass < 3; pass++) {
      for (final (dx, dy) in const [(1, 0), (0, 1)]) {
        field = [
          for (var y = 0; y < n; y++)
            for (var x = 0; x < n; x++)
              [
                for (var k = -3; k <= 3; k++)
                  field[(y + k * dy) % n * n + (x + k * dx) % n],
              ].reduce((a, b) => a + b),
        ];
      }
    }
    final peak = field.fold(0.0, (m, v) => math.max(m, v.abs()));
    final pixels = Uint8List(n * n * 4);
    for (final (i, v) in field.indexed) {
      final alpha = (v.abs() / peak * 255).round();
      // Premultiplied: brown where the pulp is thick, cream where it is thin.
      // Stored strong and thinned when painted, or rounding would tint it.
      final (r, g, b) = v < 0 ? (0.40, 0.28, 0.10) : (1.0, 0.94, 0.80);
      pixels[i * 4] = (alpha * r).round();
      pixels[i * 4 + 1] = (alpha * g).round();
      pixels[i * 4 + 2] = (alpha * b).round();
      pixels[i * 4 + 3] = alpha;
    }
    return pixels;
  }

  static Future<ui.Image> _decode(Uint8List pixels, int size) {
    final done = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      pixels,
      size,
      size,
      ui.PixelFormat.rgba8888,
      done.complete,
    );
    return done.future;
  }
}

class _GrainPainter extends CustomPainter {
  _GrainPainter(this.tile, this.pulp, this.strength);

  final ui.Image tile;
  final ui.Image pulp;
  final double strength;

  @override
  void paint(Canvas canvas, Size size) {
    void lay(
      ui.Image image,
      double scale,
      double alpha,
      FilterQuality quality,
    ) => canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..color = Color.fromRGBO(0, 0, 0, alpha)
        ..shader = ImageShader(
          image,
          TileMode.repeated,
          TileMode.repeated,
          Matrix4.diagonal3Values(scale, scale, 1).storage,
          filterQuality: quality,
        ),
    );
    lay(pulp, 9, strength * 0.09, FilterQuality.low);
    // Half scale: a fleck covers about one physical pixel on a 2x screen.
    lay(tile, 0.5, strength, FilterQuality.none);
  }

  @override
  bool shouldRepaint(_GrainPainter old) =>
      old.tile != tile || old.strength != strength;
}
