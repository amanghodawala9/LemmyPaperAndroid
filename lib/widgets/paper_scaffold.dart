import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'paper_texture.dart';
import 'ruled_line.dart';

/// Scaffold on textured paper, with a double rule under the title.
class PaperScaffold extends StatefulWidget {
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

  /// Steps aside while the reader scrolls down, so it never covers the text.
  final Widget? floatingActionButton;
  final Widget? bottomBar;
  final double toolbarHeight;
  final bool? centerTitle;
  final Widget body;

  @override
  State<PaperScaffold> createState() => _PaperScaffoldState();
}

class _PaperScaffoldState extends State<PaperScaffold> {
  bool _reading = false;

  void _setReading(bool value) {
    if (value == _reading || !mounted) return;
    setState(() => _reading = value);
  }

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    // The direction is announced before the first pixel moves, so it has to be
    // read before the position.
    if (n is UserScrollNotification) {
      switch (n.direction) {
        case ScrollDirection.reverse:
          _setReading(true);
        case ScrollDirection.forward:
          _setReading(false);
        case ScrollDirection.idle:
      }
    } else if (n.metrics.pixels <= n.metrics.minScrollExtent) {
      _setReading(false);
    }
    return false;
  }

  /// A new or shorter list may sit at the top without ever being scrolled.
  bool _onMetrics(ScrollMetricsNotification n) {
    if (n.metrics.axis == Axis.vertical &&
        n.metrics.pixels <= n.metrics.minScrollExtent) {
      _setReading(false);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final PaperScaffold(
      :title,
      :titleWidget,
      :actions,
      :leading,
      :bottom,
      :floatingActionButton,
      :bottomBar,
      :toolbarHeight,
      :centerTitle,
    ) = widget;
    // Screen reader users move by element, so the button stays put for them.
    final hideButton = _reading && !MediaQuery.accessibleNavigationOf(context);
    final hasBar = title != null || titleWidget != null || actions != null;
    // Text lines get too long to read on tablets and in landscape.
    final page = Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: floatingActionButton == null
            ? widget.body
            : NotificationListener<ScrollMetricsNotification>(
                onNotification: _onMetrics,
                child: NotificationListener<ScrollNotification>(
                  onNotification: _onScroll,
                  child: widget.body,
                ),
              ),
      ),
    );
    return PaperTexture(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        floatingActionButton: hideButton ? null : floatingActionButton,
        bottomNavigationBar: bottomBar,
        appBar: !hasBar
            ? null
            : AppBar(
                leading: leading,
                toolbarHeight: toolbarHeight,
                centerTitle: centerTitle,
                title: titleWidget ?? (title == null ? null : Text(title)),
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
