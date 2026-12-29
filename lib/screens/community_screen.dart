import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../models/community.dart';
import '../models/enums.dart';
import '../models/post.dart';
import '../providers/community_providers.dart';
import '../providers/feed_provider.dart';
import '../theme/app_theme.dart';
import '../utils/actions.dart';
import '../utils/format.dart';
import '../utils/navigation.dart';
import '../widgets/choice_menu.dart';
import '../widgets/directory_tiles.dart';
import '../widgets/figure_row.dart';
import '../widgets/notices.dart';
import '../widgets/paged_list_view.dart';
import '../widgets/paper_image.dart';
import '../widgets/paper_markdown.dart';
import '../widgets/paper_scaffold.dart';
import '../widgets/post_card.dart';
import '../widgets/ruled_line.dart';
import '../widgets/wax_seal.dart';
import 'create_post_screen.dart';

class CommunityScreen extends ConsumerStatefulWidget {
  const CommunityScreen({super.key, required this.handle});

  /// "name" or "name@host".
  final String handle;

  @override
  ConsumerState<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends ConsumerState<CommunityScreen> {
  PostSort _sort = PostSort.active;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(communityProvider(widget.handle));
    final view = async.value;
    if (view == null) {
      return PaperScaffold(
        title: widget.handle,
        body: async.hasError && !async.isLoading
            ? ErrorNotice(
                error: async.error!,
                onRetry: () => ref.invalidate(communityProvider(widget.handle)),
              )
            : const InkLoader(),
      );
    }
    final provider = feedProvider((
      listing: ListingType.all,
      sort: _sort,
      communityId: view.community.id,
    ));
    return PaperScaffold(
      title: view.community.title,
      actions: [
        if (view.community.description?.trim().isNotEmpty ?? false)
          IconButton(
            tooltip: 'About this community',
            icon: const Icon(LucideIcons.info),
            onPressed: () =>
                pushScreen<void>(context, _AboutScreen(view.community)),
          ),
      ],
      floatingActionButton: view.community.modsOnly
          ? null
          : ComposeButton(
              onPressed: () {
                if (checkLoggedIn(context, ref, 'write a post')) {
                  pushScreen<void>(
                    context,
                    CreatePostScreen(community: view.community),
                  );
                }
              },
            ),
      body: PagedListView<PostView>(
        key: ValueKey(_sort),
        value: ref.watch(provider),
        onRefresh: () => ref.read(provider.notifier).refresh(),
        onLoadMore: () => ref.read(provider.notifier).loadMore(),
        header: _Header(
          view: view,
          sort: _sort,
          onSort: (s) => setState(() => _sort = s),
        ),
        emptyTitle: 'Nothing in print',
        emptyMessage: 'No one has posted here yet.',
        itemBuilder: (_, post, _) => PostCard(
          key: ValueKey(post.post.id),
          view: post,
          showCommunity: false,
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.view, required this.sort, required this.onSort});

  final CommunityView view;
  final PostSort sort;
  final ValueChanged<PostSort> onSort;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      if (view.community.banner case final banner?)
        PaperImage(
          url: thumbnailUrl(banner, 1280),
          height: 120,
          width: double.infinity,
          covered: view.community.nsfw,
        ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        child: Column(
          children: [
            Row(
              children: [
                Portrait(
                  name: view.community.title,
                  url: view.community.icon,
                  size: 60,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    view.community.handle,
                    style: context.type.bodyMedium,
                  ),
                ),
                const SizedBox(width: 10),
                SubscribeButton(view: view),
              ],
            ),
            const SizedBox(height: 14),
            FigureRow([
              (compactNumber(view.subscribers), 'subscribers'),
              (compactNumber(view.posts), 'posts'),
              (compactNumber(view.comments), 'comments'),
            ]),
          ],
        ),
      ),
      const RuledLine(indent: 16),
      Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: ChoiceMenu(
            tooltip: 'Sort order',
            icon: LucideIcons.arrowUpDown,
            value: sort,
            values: PostSort.values,
            labelOf: (s) => s.label,
            onChanged: onSort,
          ),
        ),
      ),
    ],
  );
}

class _AboutScreen extends StatelessWidget {
  const _AboutScreen(this.community);
  final Community community;

  @override
  Widget build(BuildContext context) => PaperScaffold(
    title: community.title,
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [PaperMarkdown(community.description!)],
    ),
  );
}
