import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// The paper's nameplate, scaled to fit narrow screens and large text.
class Masthead extends StatelessWidget {
  const Masthead({super.key, required this.caption});
  final String caption;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
    child: Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'The Lemmy Paper',
            maxLines: 1,
            style: context.type.displayLarge,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          caption,
          textAlign: TextAlign.center,
          style: context.type.bodySmall!.copyWith(fontStyle: FontStyle.italic),
        ),
      ],
    ),
  );
}
