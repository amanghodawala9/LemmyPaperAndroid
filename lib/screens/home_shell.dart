import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../widgets/ruled_line.dart';
import 'communities_screen.dart';
import 'feed_screen.dart';
import 'profile_screen.dart';
import 'search_screen.dart';

/// The four sections and the bar that switches between them.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  /// Sections are built on first visit, then kept alive.
  final _visited = {0};

  static const _tabs = [
    (LucideIcons.newspaper, 'Front page'),
    (LucideIcons.library, 'Communities'),
    (LucideIcons.search, 'Search'),
    (LucideIcons.user, 'Profile'),
  ];
  static const _screens = [
    FeedScreen(),
    CommunitiesScreen(),
    SearchScreen(),
    OwnProfileScreen(),
  ];

  void _select(int i) => setState(() {
    _index = i;
    _visited.add(i);
  });

  @override
  Widget build(BuildContext context) => PopScope(
    // Back returns to the front page before it leaves the app.
    canPop: _index == 0,
    onPopInvokedWithResult: (popped, _) {
      if (!popped) _select(0);
    },
    child: Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          for (var i = 0; i < _screens.length; i++)
            _visited.contains(i) ? _screens[i] : const SizedBox.shrink(),
        ],
      ),
      bottomNavigationBar: _NavBar(index: _index, onSelect: _select),
    ),
  );
}

class _NavBar extends StatelessWidget {
  const _NavBar({required this.index, required this.onSelect});

  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final paper = context.paper;
    return Material(
      color: paper.sunken,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const RuledLine(),
            Row(
              children: [
                for (final (i, (icon, label)) in _HomeShellState._tabs.indexed)
                  Expanded(
                    child: Semantics(
                      selected: i == index,
                      button: true,
                      child: InkWell(
                        onTap: () => onSelect(i),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(2, 10, 2, 8),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                icon,
                                size: 21,
                                color: i == index
                                    ? paper.stampRed
                                    : paper.inkFaint,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.type.labelSmall!.copyWith(
                                  height: 1.1,
                                  color: i == index
                                      ? paper.stampRed
                                      : paper.inkFaint,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
