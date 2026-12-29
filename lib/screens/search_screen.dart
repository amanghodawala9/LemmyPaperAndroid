import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../models/community.dart';
import '../models/enums.dart';
import '../models/person.dart';
import '../models/post.dart';
import '../providers/search_provider.dart';
import '../widgets/directory_tiles.dart';
import '../widgets/notices.dart';
import '../widgets/paged_list_view.dart';
import '../widgets/paper_scaffold.dart';
import '../widgets/post_card.dart';
import '../widgets/ruled_line.dart';
import '../widgets/search_field.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  String _text = '';

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: SearchType.values.length,
    child: PaperScaffold(
      toolbarHeight: 72,
      titleWidget: SearchField(
        hint: 'Search posts, communities, people',
        onChanged: (t) => setState(() => _text = t),
      ),
      bottom: TabBar(
        tabs: [for (final t in SearchType.values) Tab(text: t.label)],
      ),
      body: _text.isEmpty
          ? const NoticeCard(
              icon: LucideIcons.search,
              title: 'Look something up',
              message: 'Results cover everything this instance knows about.',
            )
          : TabBarView(
              children: [
                for (final type in SearchType.values)
                  _Results(
                    key: ValueKey((_text, type)),
                    query: (text: _text, type: type),
                  ),
              ],
            ),
    ),
  );
}

class _Results extends ConsumerWidget {
  const _Results({super.key, required this.query});
  final SearchQuery query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = searchProvider(query);
    final cards = query.type == SearchType.posts;
    return PagedListView<Object>(
      value: ref.watch(provider),
      onRefresh: () => ref.read(provider.notifier).refresh(),
      onLoadMore: () => ref.read(provider.notifier).loadMore(),
      padding: cards
          ? const EdgeInsets.fromLTRB(16, 16, 16, 32)
          : const EdgeInsets.only(bottom: 32),
      separator: cards
          ? const SizedBox(height: 16)
          : const RuledLine(indent: 16),
      stories: cards,
      emptyTitle: 'No match',
      emptyMessage: 'Nothing found for “${query.text}”.',
      itemBuilder: (_, item, _) => switch (item) {
        PostView() => PostCard(view: item),
        CommunityView() => CommunityTile(view: item),
        PersonView() => PersonTile(view: item),
        _ => const SizedBox.shrink(),
      },
    );
  }
}
