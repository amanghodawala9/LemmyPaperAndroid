import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'paper_markdown.dart';

/// Multi-line Markdown field with a proof view.
class MarkdownEditor extends StatefulWidget {
  const MarkdownEditor({
    super.key,
    required this.controller,
    required this.label,
    this.autofocus = false,
    this.minLines = 8,
    this.enabled = true,
  });

  final TextEditingController controller;
  final String label;
  final bool autofocus;
  final int minLines;
  final bool enabled;

  @override
  State<MarkdownEditor> createState() => _MarkdownEditorState();
}

class _MarkdownEditorState extends State<MarkdownEditor> {
  bool _preview = false;

  @override
  Widget build(BuildContext context) {
    final p = context.paper;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_preview)
          Container(
            constraints: const BoxConstraints(minHeight: 180),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.raised,
              border: Border.all(color: p.rule),
              borderRadius: BorderRadius.circular(AppTheme.cornerRadius),
            ),
            child: widget.controller.text.trim().isEmpty
                ? Text('Nothing written yet.', style: context.type.bodySmall)
                : PaperMarkdown(widget.controller.text),
          )
        else
          TextField(
            controller: widget.controller,
            enabled: widget.enabled,
            autofocus: widget.autofocus,
            minLines: widget.minLines,
            maxLines: null,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            style: context.type.bodyLarge,
            decoration: InputDecoration(
              labelText: widget.label,
              alignLabelWithHint: true,
            ),
          ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () => setState(() => _preview = !_preview),
            icon: Icon(
              _preview ? LucideIcons.penLine : LucideIcons.eye,
              size: 17,
            ),
            label: Text(_preview ? 'Keep writing' : 'Preview'),
          ),
        ),
      ],
    );
  }
}

/// Asks before a page with unsent writing is left.
class DraftGuard extends StatelessWidget {
  const DraftGuard({super.key, required this.controllers, required this.child});

  final List<TextEditingController> controllers;
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge(controllers),
    builder: (context, _) => PopScope(
      canPop: controllers.every((c) => c.text.trim().isEmpty),
      onPopInvokedWithResult: (popped, _) async {
        if (popped) return;
        final discard = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Discard your draft?'),
            content: const Text('What you wrote has not been posted.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Keep writing'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(
                  'Discard',
                  style: TextStyle(color: context.paper.stampRed),
                ),
              ),
            ],
          ),
        );
        if ((discard ?? false) && context.mounted) Navigator.of(context).pop();
      },
      child: child,
    ),
  );
}
