import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'paper_card.dart';

/// Blank stories in the shape of the real ones, shown while a list loads, so
/// nothing jumps when the text arrives.
class StorySkeletons extends StatelessWidget {
  const StorySkeletons({super.key});

  @override
  Widget build(BuildContext context) => _Breathing(
    child: Column(
      children: [
        for (var i = 0; i < 4; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: PaperCard(
              deckled: true,
              seed: i,
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Bar(0.35, 11),
                  SizedBox(height: 16),
                  _Bar(1, 18),
                  SizedBox(height: 8),
                  _Bar(0.7, 18),
                  SizedBox(height: 18),
                  _Bar(1, 10),
                  SizedBox(height: 8),
                  _Bar(0.85, 10),
                  SizedBox(height: 24),
                  _Bar(0.4, 22),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

/// The same for directory rows and comments.
class RowSkeletons extends StatelessWidget {
  const RowSkeletons({super.key, this.count = 7});
  final int count;

  @override
  Widget build(BuildContext context) => _Breathing(
    child: Column(
      children: [
        for (var i = 0; i < count; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                CircleAvatar(radius: 21, backgroundColor: context.paper.sunken),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Bar(0.55, 14),
                      SizedBox(height: 8),
                      _Bar(0.8, 10),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

class _Bar extends StatelessWidget {
  const _Bar(this.fraction, this.height);
  final double fraction;
  final double height;

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    widthFactor: fraction,
    child: Container(
      height: height,
      decoration: BoxDecoration(
        color: context.paper.sunken,
        borderRadius: BorderRadius.circular(2),
      ),
    ),
  );
}

/// A slow fade in and out. Still when the device asks for less motion.
class _Breathing extends StatefulWidget {
  const _Breathing({required this.child});
  final Widget child;

  @override
  State<_Breathing> createState() => _BreathingState();
}

class _BreathingState extends State<_Breathing>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    value: 1,
    lowerBound: 0.55,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading',
    child: ExcludeSemantics(
      child: FadeTransition(opacity: _controller, child: widget.child),
    ),
  );
}
