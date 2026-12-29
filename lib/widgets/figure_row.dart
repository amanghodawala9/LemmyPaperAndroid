import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Key figures side by side, number over name.
class FigureRow extends StatelessWidget {
  const FigureRow(this.figures, {super.key});
  final List<(String, String)> figures;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final (value, name) in figures)
        Expanded(
          child: MergeSemantics(
            child: Column(
              children: [
                Text(value, style: context.type.titleLarge),
                Text(
                  name,
                  textAlign: TextAlign.center,
                  style: context.type.bodySmall!.copyWith(height: 1.2),
                ),
              ],
            ),
          ),
        ),
    ],
  );
}
