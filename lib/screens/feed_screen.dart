import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../models/enums.dart';
import '../models/post.dart';
import '../providers/feed_provider.dart';
import '../providers/session_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_theme.dart';
import '../utils/actions.dart';
import '../utils/format.dart';
import '../utils/navigation.dart';
import '../widgets/choice_menu.dart';
import '../widgets/masthead.dart';
import '../widgets/paged_list_view.dart';
import '../widgets/paper_scaffold.dart';
import '../widgets/post_card.dart';
import '../widgets/ruled_line.dart';
import '../widgets/wax_seal.dart';
import 'create_post_screen.dart';

class FeedScreen extends ConsumerWidget {
  const FeedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(apiProvider).account;
    final settings = ref.watch(settingsProvider);
    // Guests have no subscriptions, so show them everything instead.
    final listing =
        settings.listing == ListingType.subscribed && !account.isLoggedIn
        ? ListingType.all
        : settings.listing;
    final provider = feedProvider((
      listing: listing,
      sort: settings.sort,
      communityId: null,
    ));

    return PaperScaffold(
      floatingActionButton: ComposeButton(
        onPressed: () {
          if (checkLoggedIn(context, ref, 'write a post')) {
            pushScreen<void>(context, const CreatePostScreen());
          }
        },
      ),
      body: SafeArea(
        bottom: false,
        child: PagedListView<PostView>(
          // A new list per query, so it starts at the top.
          key: ValueKey((listing, settings.sort)),
          value: ref.watch(provider),
          onRefresh: () => ref.read(provider.notifier).refresh(),
          onLoadMore: () => ref.read(provider.notifier).loadMore(),
          header: Masthead(
            caption: '${account.instance}  ·  ${longDate(DateTime.now())}',
          ),
          pinned: _SectionBar(
            listing: listing,
            listings: [
              for (final l in ListingType.values)
                if (l != ListingType.subscribed || account.isLoggedIn) l,
            ],
            sort: settings.sort,
          ),
          emptyTitle: 'Nothing in print',
          emptyMessage: listing == ListingType.subscribed
              ? 'Subscribe to a few communities and their posts will appear here.'
              : 'No posts match this view.',
          itemBuilder: (_, view, i) =>
              PostCard(key: ValueKey(view.post.id), view: view, lead: i == 0),
        ),
      ),
    );
  }
}

/// Sections on the left, sort order on the right, above a double rule.
class _SectionBar extends ConsumerWidget {
  const _SectionBar({
    required this.listing,
    required this.listings,
    required this.sort,
  });

  final ListingType listing;
  final List<ListingType> listings;
  final PostSort sort;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paper = context.paper;
    final settings = ref.read(settingsProvider.notifier);
    return Material(
      color: paper.paper,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const RuledLine(indent: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final l in listings)
                          _Section(
                            label: l.label,
                            selected: l == listing,
                            onTap: () => settings.update(listing: l),
                          ),
                      ],
                    ),
                  ),
                ),
                ChoiceMenu(
                  tooltip: 'Sort order',
                  icon: LucideIcons.arrowUpDown,
                  value: sort,
                  values: PostSort.values,
                  labelOf: (s) => s.label,
                  onChanged: (s) => settings.update(sort: s),
                ),
              ],
            ),
          ),
          RuledLine.double(color: paper.inkSoft),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final paper = context.paper;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 9),
          alignment: Alignment.center,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  width: 2,
                  color: selected ? paper.stampRed : Colors.transparent,
                ),
              ),
            ),
            child: Text(
              label,
              style: context.type.labelLarge!.copyWith(
                color: selected ? paper.ink : paper.inkFaint,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
