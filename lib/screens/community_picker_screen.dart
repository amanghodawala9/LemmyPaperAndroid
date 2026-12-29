import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/community.dart';
import '../models/enums.dart';
import '../providers/community_providers.dart';
import '../providers/search_provider.dart';
import '../widgets/directory_tiles.dart';
import '../widgets/paged_list_view.dart';
import '../widgets/paper_scaffold.dart';
import '../widgets/ruled_line.dart';
import '../widgets/search_field.dart';

/// Subscriptions first, search for everything else. Pops with a [Community].
class CommunityPickerScreen extends ConsumerStatefulWidget {
  const CommunityPickerScreen({super.key});

  @override
  ConsumerState<CommunityPickerScreen> createState() =>
      _CommunityPickerScreenState();
}

class _CommunityPickerScreenState extends ConsumerState<CommunityPickerScreen> {
  String _text = '';

  Widget _tile(BuildContext context, Object item, int _) {
    final view = item as CommunityView;
    return CommunityTile(
      view: view,
      onPick: () => Navigator.of(context).pop(view.community),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget list;
    if (_text.isEmpty) {
      final provider = communityListProvider(ListingType.subscribed);
      list = PagedListView<CommunityView>(
        value: ref.watch(provider),
        onRefresh: () => ref.read(provider.notifier).refresh(),
        onLoadMore: () => ref.read(provider.notifier).loadMore(),
        itemBuilder: _tile,
        padding: const EdgeInsets.only(bottom: 32),
        separator: const RuledLine(indent: 16),
        stories: false,
        emptyTitle: 'No subscriptions yet',
        emptyMessage: 'Search above to find any community.',
      );
    } else {
      final provider = searchProvider((
        text: _text,
        type: SearchType.communities,
      ));
      list = PagedListView<Object>(
        key: ValueKey(_text),
        value: ref.watch(provider),
        onRefresh: () => ref.read(provider.notifier).refresh(),
        onLoadMore: () => ref.read(provider.notifier).loadMore(),
        itemBuilder: _tile,
        padding: const EdgeInsets.only(bottom: 32),
        separator: const RuledLine(indent: 16),
        stories: false,
        emptyTitle: 'No match',
        emptyMessage: 'No community is called “$_text”.',
      );
    }
    return PaperScaffold(
      title: 'Choose a community',
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: SearchField(
              hint: 'Search communities',
              onChanged: (t) => setState(() => _text = t),
            ),
          ),
          Expanded(child: list),
        ],
      ),
    );
  }
}
