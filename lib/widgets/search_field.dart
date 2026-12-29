import 'dart:async';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Search box that reports its text once typing pauses.
class SearchField extends StatefulWidget {
  const SearchField({
    super.key,
    required this.hint,
    required this.onChanged,
    this.autofocus = false,
  });

  final String hint;
  final ValueChanged<String> onChanged;
  final bool autofocus;

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  final _controller = TextEditingController();
  Timer? _pause;

  @override
  void dispose() {
    _pause?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _emit(String text) {
    _pause?.cancel();
    widget.onChanged(text.trim());
  }

  void _typed(String text) {
    _pause?.cancel();
    _pause = Timer(const Duration(milliseconds: 450), () => _emit(text));
    setState(() {}); // Shows or hides the clear button.
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _controller,
    autofocus: widget.autofocus,
    autocorrect: false,
    textInputAction: TextInputAction.search,
    onChanged: _typed,
    onSubmitted: _emit,
    decoration: InputDecoration(
      hintText: widget.hint,
      isDense: true,
      prefixIcon: const Icon(LucideIcons.search, size: 19),
      suffixIcon: _controller.text.isEmpty
          ? null
          : IconButton(
              tooltip: 'Clear',
              icon: const Icon(LucideIcons.x, size: 19),
              onPressed: () {
                setState(_controller.clear);
                _emit('');
              },
            ),
    ),
  );
}
