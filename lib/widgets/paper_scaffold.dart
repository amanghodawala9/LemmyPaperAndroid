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
    this.bottomBar,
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
  final Widget? bottomBar;
  final double toolbarHeight;
  final bool? centerTitle;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final hasBar = title != null || titleWidget != null || actions != null;
    // Text lines get too long to read on tablets and in landscape.
    final page = Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: body,
      ),
    );
    return PaperTexture(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        floatingActionButton: floatingActionButton,
        bottomNavigationBar: bottomBar,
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
        // An AppBar sets the status bar icons itself.
        body: hasBar
            ? page
            : AnnotatedRegion(
                value: Theme.of(context).appBarTheme.systemOverlayStyle!,
                child: page,
              ),
      ),
    );
  }
}
