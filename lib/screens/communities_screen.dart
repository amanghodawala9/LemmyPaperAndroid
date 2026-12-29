import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/community.dart';
import '../models/enums.dart';
import '../providers/community_providers.dart';
import '../providers/session_provider.dart';
import '../widgets/directory_tiles.dart';
import '../widgets/paged_list_view.dart';
import '../widgets/paper_scaffold.dart';
import '../widgets/ruled_line.dart';

class CommunitiesScreen extends ConsumerWidget {
  const CommunitiesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tabs = [
      if (ref.watch(isLoggedInProvider)) ListingType.subscribed,
      ListingType.local,
      ListingType.all,
    ];
    return DefaultTabController(
      length: tabs.length,
      child: PaperScaffold(
        title: 'Communities',
        bottom: TabBar(tabs: [for (final t in tabs) Tab(text: t.label)]),
        body: TabBarView(children: [for (final t in tabs) _Directory(t)]),
      ),
    );
  }
}

class _Directory extends ConsumerStatefulWidget {
  const _Directory(this.listing);
  final ListingType listing;

  @override
  ConsumerState<_Directory> createState() => _DirectoryState();
}

class _DirectoryState extends ConsumerState<_Directory>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final provider = communityListProvider(widget.listing);
    return PagedListView<CommunityView>(
      value: ref.watch(provider),
      onRefresh: () => ref.read(provider.notifier).refresh(),
      onLoadMore: () => ref.read(provider.notifier).loadMore(),
      padding: const EdgeInsets.only(bottom: 32),
      separator: const RuledLine(indent: 16),
      stories: false,
      emptyTitle: 'No communities here',
      emptyMessage: widget.listing == ListingType.subscribed
          ? 'Find some under All and subscribe.'
          : null,
      itemBuilder: (_, view, _) => CommunityTile(view: view),
    );
  }
}
