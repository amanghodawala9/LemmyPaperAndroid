import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Printer's rules: a hairline, or the thick-and-thin pair used in mastheads.
class RuledLine extends StatelessWidget {
  const RuledLine({super.key, this.color, this.indent = 0}) : _double = false;
  const RuledLine.double({super.key, this.color, this.indent = 0})
    : _double = true;

  final Color? color;
  final double indent;
  final bool _double;

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? context.paper.rule;
    Widget line(double height) => ColoredBox(
      color: color,
      child: SizedBox(height: height, width: double.infinity),
    );
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: indent),
      child: _double
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [line(1.8), const SizedBox(height: 2), line(0.7)],
            )
          : line(0.8),
    );
  }
}
