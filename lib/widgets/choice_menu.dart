import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// The current choice as text, opening a menu of alternatives.
class ChoiceMenu<T> extends StatelessWidget {
  const ChoiceMenu({
    super.key,
    required this.value,
    required this.values,
    required this.labelOf,
    required this.onChanged,
    required this.tooltip,
    this.icon,
  });

  final T value;
  final List<T> values;
  final String Function(T) labelOf;
  final ValueChanged<T> onChanged;
  final String tooltip;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final paper = context.paper;
    return PopupMenuButton<T>(
      tooltip: tooltip,
      initialValue: value,
      onSelected: onChanged,
      position: PopupMenuPosition.under,
      itemBuilder: (_) => [
        for (final v in values)
          PopupMenuItem(value: v, child: Text(labelOf(v))),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 15, color: paper.sepia),
              const SizedBox(width: 7),
            ],
            Text(
              labelOf(value),
              style: context.type.labelLarge!.copyWith(color: paper.sepia),
            ),
            const SizedBox(width: 3),
            Icon(LucideIcons.chevronDown, size: 15, color: paper.sepia),
          ],
        ),
      ),
    );
  }
}
