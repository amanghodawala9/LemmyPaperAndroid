import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../utils/navigation.dart';
import 'paper_image.dart';

/// A run of Markdown, or a spoiler block with a title.
typedef MarkdownPart = ({String? spoilerTitle, String text});

/// Splits out Lemmy's spoiler blocks, which Markdown parsers do not know:
///
///     ::: spoiler Title
///     hidden text
///     :::
List<MarkdownPart> splitSpoilers(String source) {
  final pattern = RegExp(
    r'^[ \t]*:{3,}[ \t]*spoiler[ \t]*(.*)\n([\s\S]*?)(?:^[ \t]*:{3,}[ \t]*$|$(?![\s\S]))',
    multiLine: true,
  );
  final parts = <MarkdownPart>[];
  void addText(String text) {
    if (text.trim().isNotEmpty) parts.add((spoilerTitle: null, text: text));
  }

  var end = 0;
  final text = source.replaceAll('\r\n', '\n');
  for (final m in pattern.allMatches(text)) {
    addText(text.substring(end, m.start));
    final title = m[1]!.trim();
    parts.add((spoilerTitle: title.isEmpty ? 'Spoiler' : title, text: m[2]!));
    end = m.end;
  }
  addText(text.substring(end));
  return parts;
}

/// Post and comment text, set in the app's type.
class PaperMarkdown extends StatelessWidget {
  const PaperMarkdown(this.source, {super.key, this.small = false});

  final String source;

  /// Comment size rather than article size.
  final bool small;

  @override
  Widget build(BuildContext context) {
    final style = _style(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final part in splitSpoilers(source))
          if (part.spoilerTitle case final title?)
            _Spoiler(title: title, child: _body(context, part.text, style))
          else
            _body(context, part.text, style),
      ],
    );
  }

  Widget _body(BuildContext context, String text, MarkdownStyleSheet style) =>
      MarkdownBody(
        data: text,
        styleSheet: style,
        extensionSet: md.ExtensionSet.gitHubWeb,
        onTapLink: (_, href, _) => openLink(context, href),
        // ignore: deprecated_member_use
        imageBuilder: (uri, _, alt) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: PaperImage(
            url: '$uri',
            fullUrl: '$uri',
            fit: BoxFit.contain,
            semanticLabel: alt,
          ),
        ),
      );

  MarkdownStyleSheet _style(BuildContext context) {
    final p = context.paper;
    final t = context.type;
    final body = small ? t.bodyMedium! : t.bodyLarge!;
    final code = TextStyle(
      fontFamily: 'monospace',
      fontSize: body.fontSize! * 0.8,
      color: p.ink,
      backgroundColor: p.sunken,
    );
    return MarkdownStyleSheet.fromMaterialUiTheme(Theme.of(context)).copyWith(
      p: body,
      a: body.copyWith(
        color: p.stampBlue,
        decoration: TextDecoration.underline,
        decorationColor: p.stampBlue.withValues(alpha: 0.5),
      ),
      listBullet: body,
      h1: t.headlineSmall,
      h2: t.titleLarge,
      h3: t.titleMedium,
      h4: t.titleSmall,
      h5: t.titleSmall,
      h6: t.titleSmall,
      code: code,
      blockSpacing: 10,
      blockquote: body.copyWith(color: p.inkSoft, fontStyle: FontStyle.italic),
      blockquotePadding: const EdgeInsets.fromLTRB(14, 2, 8, 2),
      blockquoteDecoration: BoxDecoration(
        border: Border(left: BorderSide(color: p.sepia, width: 2)),
      ),
      codeblockPadding: const EdgeInsets.all(12),
      codeblockDecoration: BoxDecoration(
        color: p.sunken,
        border: Border.all(color: p.rule),
        borderRadius: BorderRadius.circular(2),
      ),
      tableBorder: TableBorder.all(color: p.rule, width: 0.8),
      tableHead: t.labelLarge,
      tableBody: t.bodyMedium,
      horizontalRuleDecoration: BoxDecoration(
        border: Border(top: BorderSide(color: p.rule)),
      ),
    );
  }
}

class _Spoiler extends StatefulWidget {
  const _Spoiler({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  State<_Spoiler> createState() => _SpoilerState();
}

class _SpoilerState extends State<_Spoiler> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final p = context.paper;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: p.sunken,
        border: Border.all(color: p.rule),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              button: true,
              expanded: _open,
              child: InkWell(
                onTap: () => setState(() => _open = !_open),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _open ? LucideIcons.eye : LucideIcons.eyeOff,
                        size: 17,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          widget.title,
                          style: context.type.labelLarge,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (_open)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: widget.child,
              ),
          ],
        ),
      ),
    );
  }
}
