import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'paper_texture.dart';
import 'ruled_line.dart';

/// Scaffold on textured paper, with a double rule under the title.
class PaperScaffold extends StatelessWidget {
  const PaperScaffold({
    super.key,
    this.title,
    this.titleWidget,
    this.actions,
    this.leading,
    this.bottom,
    this.floatingActionButton,
    this.toolbarHeight = kToolbarHeight,
    this.centerTitle,
    required this.body,
  });

  final String? title;

  /// Replaces [title] when a plain string is not enough.
  final Widget? titleWidget;
  final List<Widget>? actions;
  final Widget? leading;

  /// Sits between the title and the rule, usually a [TabBar].
  final PreferredSizeWidget? bottom;
  final Widget? floatingActionButton;
  final double toolbarHeight;
  final bool? centerTitle;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final hasBar = title != null || titleWidget != null || actions != null;
    return PaperTexture(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        floatingActionButton: floatingActionButton,
        appBar: !hasBar
            ? null
            : AppBar(
                leading: leading,
                toolbarHeight: toolbarHeight,
                centerTitle: centerTitle,
                title: titleWidget ?? (title == null ? null : Text(title!)),
                actions: actions,
                bottom: PreferredSize(
                  preferredSize: Size.fromHeight(
                    (bottom?.preferredSize.height ?? 0) + 5,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ?bottom,
                      RuledLine.double(color: context.paper.inkSoft),
                    ],
                  ),
                ),
              ),
        body: body,
      ),
    );
  }
}
