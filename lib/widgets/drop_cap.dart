import 'dart:math' as math;

import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// A plain paragraph opening with a two-line initial. Text that is too short
/// or does not start with a letter is set normally.
class DropCapText extends StatelessWidget {
  const DropCapText(this.text, {super.key, required this.style, this.maxLines});

  final String text;
  final TextStyle style;
  final int? maxLines;

  static bool suits(String text) =>
      text.length >= 110 && RegExp(r'^[A-Za-zÀ-ÖØ-öø-ɏ]').hasMatch(text);

  @override
  Widget build(BuildContext context) {
    if (!suits(text)) {
      return Text(
        text,
        style: style,
        maxLines: maxLines,
        overflow: maxLines == null ? null : TextOverflow.ellipsis,
      );
    }
    final scaler = MediaQuery.textScalerOf(context);
    final color = context.paper.stampRed;
    return Semantics(
      label: text,
      child: LayoutBuilder(
        builder: (context, box) {
          final painter = _DropCapPainter(
            text: text,
            style: style,
            color: color,
            scaler: scaler,
            width: box.maxWidth,
            maxLines: maxLines,
          );
          return CustomPaint(
            size: Size(box.maxWidth, painter.height),
            painter: painter,
          );
        },
      ),
    );
  }
}

class _DropCapPainter extends CustomPainter {
  _DropCapPainter({
    required this.text,
    required this.style,
    required this.color,
    required this.scaler,
    required this.width,
    required this.maxLines,
  }) {
    TextPainter lay(String s, TextStyle style, double w, {int? lines}) =>
        TextPainter(
          text: TextSpan(text: s, style: style),
          textDirection: TextDirection.ltr,
          textScaler: scaler,
          maxLines: lines,
          ellipsis: lines == null ? null : '…',
        )..layout(maxWidth: math.max(0, w));

    // The initial reaches from the second baseline up to the first line's
    // x-height. 0.708 is Playfair Display's cap height.
    final size = style.fontSize!;
    _cap = lay(
      text[0].toUpperCase(),
      GoogleFonts.playfairDisplay(
        fontWeight: FontWeight.w900,
        fontSize: size * (style.height! + 0.62) / 0.708,
        height: 1,
        color: color,
      ),
      width,
    );
    _inset = _cap.width + 7;

    final rest = text.substring(1);
    final beside = lay(rest, style, width - _inset);
    final lines = beside.computeLineMetrics();
    var split = rest.length;
    if (lines.length > 2) {
      final second = lines[1];
      final position = beside.getPositionForOffset(
        Offset(second.left + second.width / 2, second.baseline - 2),
      );
      split = beside.getLineBoundary(position).end;
    }
    _beside = lay(rest.substring(0, split).trimRight(), style, width - _inset);
    final tail = rest.substring(split).trimLeft();
    if (tail.isNotEmpty) {
      _below = lay(
        tail,
        style,
        width,
        lines: maxLines == null ? null : math.max(1, maxLines! - 2),
      );
    }
    final metrics = _beside.computeLineMetrics();
    _capBaseline = metrics[math.min(1, metrics.length - 1)].baseline;
  }

  final String text;
  final TextStyle style;
  final Color color;
  final TextScaler scaler;
  final double width;
  final int? maxLines;

  late final TextPainter _cap;
  late final TextPainter _beside;
  TextPainter? _below;
  late final double _inset;
  late final double _capBaseline;

  double get height => _beside.height + (_below?.height ?? 0);

  @override
  void paint(Canvas canvas, Size size) {
    final ascent = _cap.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    _cap.paint(canvas, Offset(0, _capBaseline - ascent));
    _beside.paint(canvas, Offset(_inset, 0));
    _below?.paint(canvas, Offset(0, _beside.height));
  }

  @override
  bool shouldRepaint(_DropCapPainter old) =>
      old.text != text ||
      old.style != style ||
      old.color != color ||
      old.scaler != scaler ||
      old.width != width;
}
