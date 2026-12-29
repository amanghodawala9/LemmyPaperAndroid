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
import '../widgets/paged_list_view.dart';
import '../widgets/paper_scaffold.dart';
import '../widgets/post_card.dart';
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
      centerTitle: true,
      toolbarHeight: 84,
      titleWidget: _Masthead(instance: account.instance),
      floatingActionButton: ComposeButton(
        onPressed: () {
          if (checkLoggedIn(context, ref, 'write a post')) {
            pushScreen<void>(context, const CreatePostScreen());
          }
        },
      ),
      body: PagedListView<PostView>(
        // A new list per query, so it starts at the top.
        key: ValueKey((listing, settings.sort)),
        value: ref.watch(provider),
        onRefresh: () => ref.read(provider.notifier).refresh(),
        onLoadMore: () => ref.read(provider.notifier).loadMore(),
        header: Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              ChoiceMenu(
                tooltip: 'Which communities',
                value: listing,
                values: [
                  for (final l in ListingType.values)
                    if (l != ListingType.subscribed || account.isLoggedIn) l,
                ],
                labelOf: (l) => l.label,
                onChanged: (l) =>
                    ref.read(settingsProvider.notifier).update(listing: l),
              ),
              ChoiceMenu(
                tooltip: 'Sort order',
                icon: LucideIcons.arrowUpDown,
                value: settings.sort,
                values: PostSort.values,
                labelOf: (s) => s.label,
                onChanged: (s) =>
                    ref.read(settingsProvider.notifier).update(sort: s),
              ),
            ],
          ),
        ),
        emptyTitle: 'Nothing in print',
        emptyMessage: listing == ListingType.subscribed
            ? 'Subscribe to a few communities and their posts will appear here.'
            : 'No posts match this view.',
        itemBuilder: (_, view, i) =>
            PostCard(key: ValueKey(view.post.id), view: view, lead: i == 0),
      ),
    );
  }
}

class _Masthead extends StatelessWidget {
  const _Masthead({required this.instance});
  final String instance;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Column(
      children: [
        Text('The Lemmy Paper', style: context.type.displaySmall),
        const SizedBox(height: 3),
        Text(
          '$instance  ·  ${longDate(DateTime.now())}',
          style: context.type.bodySmall!.copyWith(fontStyle: FontStyle.italic),
        ),
      ],
    ),
  );
}

class ComposeButton extends StatelessWidget {
  const ComposeButton({super.key, required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FloatingActionButton(
    heroTag: null, // Several screens in the stack have one.
    tooltip: 'Write a post',
    onPressed: onPressed,
    backgroundColor: context.paper.stampRed,
    foregroundColor: context.paper.raised,
    elevation: 3,
    shape: const CircleBorder(),
    child: const Icon(LucideIcons.feather, size: 23),
  );
}
