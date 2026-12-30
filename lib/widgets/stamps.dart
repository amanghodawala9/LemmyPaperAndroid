import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../utils/format.dart';

/// Up arrow, score, down arrow. A cast vote is inked over with a round stamp.
class VoteStamps extends StatelessWidget {
  const VoteStamps({
    super.key,
    required this.score,
    required this.myVote,
    required this.onVote,
    this.compact = false,
  });

  final int score;

  /// 1, 0 or -1.
  final int myVote;

  /// Receives the new vote. Tapping an active stamp withdraws it with 0.
  final ValueChanged<int> onVote;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final paper = context.paper;
    final tint = switch (myVote) {
      > 0 => paper.stampRed,
      < 0 => paper.stampBlue,
      _ => paper.inkSoft,
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ArrowStamp(
          up: true,
          active: myVote > 0,
          compact: compact,
          onTap: () => onVote(myVote > 0 ? 0 : 1),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 20),
          child: Padding(
            padding: AppTheme.stampInset,
            child: Text(
              compactNumber(score),
              semanticsLabel: '$score points',
              textAlign: TextAlign.center,
              style: AppTheme.stamp(tint, size: compact ? 13 : 14.5),
            ),
          ),
        ),
        _ArrowStamp(
          up: false,
          active: myVote < 0,
          compact: compact,
          onTap: () => onVote(myVote < 0 ? 0 : -1),
        ),
      ],
    );
  }
}

class _ArrowStamp extends StatelessWidget {
  const _ArrowStamp({
    required this.up,
    required this.active,
    required this.compact,
    required this.onTap,
  });

  final bool up;
  final bool active;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final paper = context.paper;
    final still = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      selected: active,
      label: up ? 'Upvote' : 'Downvote',
      child: InkResponse(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        radius: 24,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            // The stamp lands from above: it starts large and settles.
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: active ? 1 : 0),
              duration: still
                  ? Duration.zero
                  : const Duration(milliseconds: 190),
              curve: Curves.easeOut,
              builder: (context, t, _) => CustomPaint(
                size: Size.square(compact ? 26 : 30),
                painter: _ArrowPainter(
                  up: up,
                  pressed: t,
                  idle: paper.inkFaint,
                  inked: up ? paper.stampRed : paper.stampBlue,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A pen-drawn arrow: slightly bowed strokes that overshoot at the tip.
class _ArrowPainter extends CustomPainter {
  _ArrowPainter({
    required this.up,
    required this.pressed,
    required this.idle,
    required this.inked,
  });

  final bool up;
  final double pressed;
  final Color idle;
  final Color inked;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 30;
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..scale(s, up ? s : -s);

    if (pressed > 0) {
      canvas
        ..save()
        ..rotate(-0.16)
        ..scale(1.5 - 0.5 * pressed);
      final ring = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..color = inked.withValues(alpha: pressed);
      canvas.drawCircle(
        Offset.zero,
        14,
        Paint()..color = inked.withValues(alpha: 0.13 * pressed),
      );
      // Arcs of uneven weight with gaps, where the rubber missed the paper.
      const arcs = [
        (0.1, 1.7, 1.8),
        (1.95, 1.2, 1.2),
        (3.3, 1.5, 2.0),
        (4.95, 1.25, 1.4),
      ];
      for (final (start, sweep, width) in arcs) {
        canvas.drawArc(
          Rect.fromCircle(center: Offset.zero, radius: 14),
          start,
          sweep,
          false,
          ring..strokeWidth = width,
        );
      }
      canvas.restore();
    }

    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 1.7 + 0.5 * pressed
      ..color = Color.lerp(idle, inked, pressed)!;
    canvas
      ..drawPath(
        Path()
          ..moveTo(0.4, 8)
          ..quadraticBezierTo(-0.9, 0.5, 0.2, -7.6),
        pen,
      )
      ..drawPath(
        Path()
          ..moveTo(-6.2, -0.6)
          ..quadraticBezierTo(-2.6, -3.6, 0.5, -8.2)
          ..quadraticBezierTo(2.4, -4, 6.4, -1.3),
        pen,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_ArrowPainter old) =>
      old.pressed != pressed || old.idle != idle || old.inked != inked;
}

/// A small label pressed onto the page at a slight angle.
class StampLabel extends StatelessWidget {
  const StampLabel(this.text, {super.key, this.color, this.tilt = -2.5});

  final String text;
  final Color? color;

  /// Degrees.
  final double tilt;

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? context.paper.stampRed;
    return Transform.rotate(
      angle: tilt * math.pi / 180,
      child: Container(
        padding: const EdgeInsets.fromLTRB(6, 3, 6, 1),
        decoration: BoxDecoration(
          border: Border.all(color: color, width: 1.2),
          borderRadius: BorderRadius.circular(2),
        ),
        child: Text(text, style: AppTheme.stamp(color, size: 11.5)),
      ),
    );
  }
}

/// The app's main button.
class StampButton extends StatelessWidget {
  const StampButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
    this.filled = true,
    this.dense = false,
    this.settled = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;

  /// Shows progress and ignores taps.
  final bool busy;
  final bool filled;
  final bool dense;

  /// The choice has been made: pressed in and quiet, but still tappable.
  final bool settled;

  @override
  Widget build(BuildContext context) {
    final paper = context.paper;
    final enabled = onPressed != null && !busy;
    final ink = filled ? paper.stampRed : paper.sepia;
    final foreground = settled
        ? paper.inkSoft
        : filled
        ? paper.raised
        : ink;
    final button = Semantics(
      button: true,
      enabled: enabled,
      child: Opacity(
        opacity: enabled || busy ? 1 : 0.5,
        child: Material(
          color: settled
              ? paper.sunken
              : filled
              ? ink
              : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(3),
            side: BorderSide(
              color: settled ? paper.rule : ink,
              width: settled ? 1 : 1.4,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? onPressed : null,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: dense ? 40 : 50),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: dense ? 12 : 18),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (busy)
                      SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: foreground,
                        ),
                      )
                    else if (icon != null)
                      Icon(icon, size: 17, color: foreground),
                    if (busy || icon != null) const SizedBox(width: 9),
                    Flexible(
                      child: Padding(
                        padding: AppTheme.stampInset,
                        child: Text(
                          label,
                          style: AppTheme.stamp(
                            foreground,
                            size: dense ? 13 : 15,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    if (!dense) return button;
    // Dense buttons look 40 high but answer to the full 48.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: enabled ? onPressed : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: button,
      ),
    );
  }
}

class SaveButton extends StatelessWidget {
  const SaveButton({super.key, required this.saved, required this.onTap});

  final bool saved;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton(
    onPressed: onTap,
    isSelected: saved,
    tooltip: saved ? 'Remove from saved' : 'Save',
    icon: Icon(
      saved ? LucideIcons.bookmarkCheck : LucideIcons.bookmark,
      size: 20,
      color: saved ? context.paper.stampRed : context.paper.inkFaint,
    ),
  );
}
