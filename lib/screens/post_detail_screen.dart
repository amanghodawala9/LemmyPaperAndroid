import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../models/comment.dart';
import '../models/comment_tree.dart';
import '../models/enums.dart';
import '../models/post.dart';
import '../providers/overlay_provider.dart';
import '../providers/post_detail_provider.dart';
import '../theme/app_theme.dart';
import '../utils/actions.dart';
import '../utils/format.dart';
import '../utils/navigation.dart';
import '../widgets/choice_menu.dart';
import '../widgets/comment_tile.dart';
import '../widgets/notices.dart';
import '../widgets/drop_cap.dart';
import '../widgets/paper_image.dart';
import '../widgets/paper_markdown.dart';
import '../widgets/paper_scaffold.dart';
import '../widgets/photo_print.dart';
import '../widgets/post_card.dart';
import '../widgets/ruled_line.dart';
import '../widgets/skeletons.dart';
import '../widgets/stamps.dart';
import 'compose_comment_screen.dart';

class PostDetailScreen extends ConsumerStatefulWidget {
  const PostDetailScreen({super.key, required this.postId, this.preview});

  final int postId;

  /// The copy from the list, shown while the full post loads.
  final PostView? preview;

  @override
  ConsumerState<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends ConsumerState<PostDetailScreen> {
  CommentSort _sort = CommentSort.hot;

  @override
  Widget build(BuildContext context) {
    final id = widget.postId;
    final detail = ref.watch(postDetailProvider(id));
    final query = commentsProvider((postId: id, sort: _sort));
    final comments = ref.watch(query);
    final view =
        ref.watch(postOverlayProvider.select((m) => m[id])) ??
        detail.value ??
        widget.preview;

    Future<void> refresh() async {
      ref
        ..invalidate(postDetailProvider(id))
        ..invalidate(query);
      try {
        await ref.read(query.future);
      } catch (_) {
        // The thread section shows it.
      }
    }

    if (view == null) {
      return PaperScaffold(
        title: 'Post',
        body: detail.hasError && !detail.isLoading
            ? ErrorNotice(error: detail.error!, onRetry: refresh)
            : const InkLoader(),
      );
    }

    Future<void> reply([CommentView? parent]) async {
      if (!checkLoggedIn(context, ref, 'comment')) return;
      final created = await pushScreen<CommentView>(
        context,
        ComposeCommentScreen(post: view, parent: parent),
      );
      if (created == null || !mounted) return;
      ref.read(query.notifier).insert(created);
      final latest = ref.read(postOverlayProvider)[id] ?? view;
      ref
          .read(postOverlayProvider.notifier)
          .put(latest.copyWith(commentCount: latest.commentCount + 1));
    }

    return PaperScaffold(
      titleWidget: InkWell(
        onTap: () => openCommunity(context, view.community.handle),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(view.community.title, overflow: TextOverflow.ellipsis),
        ),
      ),
      actions: [
        if (view.post.apId.isNotEmpty)
          IconButton(
            tooltip: 'Open in browser',
            icon: const Icon(LucideIcons.externalLink),
            onPressed: () => openLink(context, view.post.apId),
          ),
      ],
      bottomBar: view.post.locked ? null : _ReplyBar(onTap: () => reply()),
      body: RefreshIndicator(
        onRefresh: refresh,
        color: context.paper.sepia,
        backgroundColor: context.paper.raised,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            if (comments.value?.storedAt case final storedAt?)
              SliverToBoxAdapter(child: StaleBanner(storedAt: storedAt)),
            SliverToBoxAdapter(child: _Article(view: view)),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                child: RuledLine.double(color: context.paper.inkSoft),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 12, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text('Letters', style: context.type.headlineSmall),
                    ),
                    ChoiceMenu(
                      tooltip: 'Sort comments',
                      icon: LucideIcons.arrowUpDown,
                      value: _sort,
                      values: CommentSort.values,
                      labelOf: (s) => s.label,
                      onChanged: (s) => setState(() => _sort = s),
                    ),
                  ],
                ),
              ),
            ),
            _thread(comments, query, view, reply, refresh),
            const SliverToBoxAdapter(child: SizedBox(height: 48)),
          ],
        ),
      ),
    );
  }

  Widget _thread(
    AsyncValue<CommentsState> async,
    AsyncNotifierProvider<CommentsNotifier, CommentsState> query,
    PostView view,
    Future<void> Function([CommentView?]) reply,
    VoidCallback retry,
  ) {
    final state = async.value;
    if (state == null) {
      return SliverToBoxAdapter(
        child: async.hasError && !async.isLoading
            ? ErrorNotice(error: async.error!, onRetry: retry)
            : const RowSkeletons(count: 4),
      );
    }
    if (state.comments.isEmpty) {
      return SliverToBoxAdapter(
        child: NoticeCard(
          icon: LucideIcons.mailbox,
          title: 'No letters yet',
          message: view.post.locked ? null : 'Yours could be the first.',
        ),
      );
    }
    final notifier = ref.read(query.notifier);
    final rows = buildThread(
      state.comments,
      collapsed: state.collapsed,
      exhausted: state.exhausted,
    );
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      sliver: SliverList.builder(
        itemCount: rows.length,
        itemBuilder: (context, i) {
          final row = rows[i];
          final tile = switch (row) {
            CommentRow(view: final comment) => CommentTile(
              key: ValueKey(comment.comment.id),
              view: comment,
              depth: row.depth,
              collapsed: row.collapsed,
              hiddenReplies: row.hiddenReplies,
              onToggle: () => notifier.toggleCollapsed(comment.comment.id),
              onReply: view.post.locked ? null : () => reply(comment),
            ),
            MoreRepliesRow() => ThreadIndent(
              depth: row.depth,
              child: Align(
                alignment: Alignment.centerLeft,
                child: state.loadingBranches.contains(row.parentId)
                    ? const Padding(
                        padding: EdgeInsets.all(14),
                        child: Text('Fetching…'),
                      )
                    : TextButton(
                        onPressed: () => runWithNote(
                          context,
                          ref,
                          () => notifier.loadBranch(row.parentId),
                        ),
                        child: Text(
                          row.count == 1
                              ? 'Show 1 more reply'
                              : 'Show ${row.count} more replies',
                        ),
                      ),
              ),
            ),
          };
          // A rule separates conversations, not every reply.
          if (row.depth > 0 || i == 0) return tile;
          return Column(children: [const RuledLine(indent: 8), tile]);
        },
      ),
    );
  }
}

class _Article extends StatelessWidget {
  const _Article({required this.view});
  final PostView view;

  @override
  Widget build(BuildContext context) {
    final post = view.post;
    final paper = context.paper;
    final type = context.type;
    final author = view.creator;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PostStamps(post: post),
          if (post.isPinned || post.locked || post.nsfw)
            const SizedBox(height: 10),
          Text(post.name, style: type.headlineLarge),
          const SizedBox(height: 8),
          InkWell(
            onTap: () => openProfile(context, author.handle),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Portrait(name: author.title, url: author.avatar, size: 38),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'By ${author.title}',
                          style: type.labelLarge!.copyWith(
                            color: paper.sepia,
                            height: 1.25,
                          ),
                        ),
                        Text(
                          '${timeAgo(post.published)}'
                          '${post.updated == null ? '' : ', edited'}',
                          style: type.bodySmall!.copyWith(height: 1.25),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          const RuledLine(),
          if (post.isImage) ...[
            const SizedBox(height: 22),
            PhotoPrint(
              seed: post.id,
              child: _ArticleImage(post: post),
            ),
          ] else if (post.url != null) ...[
            const SizedBox(height: 18),
            _LinkSlip(post: post),
          ],
          if (post.body?.trim().isNotEmpty ?? false) ...[
            const SizedBox(height: 18),
            _Body(post.body!.trim()),
          ],
          const SizedBox(height: 16),
          const RuledLine(),
          PostActions(view: view),
          const RuledLine(),
        ],
      ),
    );
  }
}

/// The text, with a drop cap when it opens with a plain paragraph.
class _Body extends StatelessWidget {
  const _Body(this.source);
  final String source;

  /// Anything Markdown would treat specially, bare links included.
  static final _markup = RegExp(r'[*_`~\[\]<>|\\!#:]|\n');

  @override
  Widget build(BuildContext context) {
    final text = source.replaceAll('\r\n', '\n');
    final end = text.indexOf(RegExp(r'\n\s*\n'));
    final first = end < 0 ? text : text.substring(0, end);
    if (!DropCapText.suits(first) || first.contains(_markup)) {
      return PaperMarkdown(text);
    }
    final rest = end < 0 ? '' : text.substring(end).trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropCapText(first, style: context.type.bodyLarge!),
        if (rest.isNotEmpty) ...[
          const SizedBox(height: 10),
          PaperMarkdown(rest),
        ],
      ],
    );
  }
}

/// Keeps commenting in thumb's reach however long the thread is.
class _ReplyBar extends StatelessWidget {
  const _ReplyBar({required this.onTap});
  final VoidCallback onTap;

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
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Material(
                color: paper.raised,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.cornerRadius),
                  side: BorderSide(color: paper.rule),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Icon(LucideIcons.penLine, size: 18, color: paper.sepia),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Add a comment',
                            style: context.type.bodyMedium!.copyWith(
                              color: paper.inkFaint,
                            ),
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
      ),
    );
  }
}

/// Sensitive pictures stay covered until the reader asks.
class _ArticleImage extends StatefulWidget {
  const _ArticleImage({required this.post});
  final Post post;

  @override
  State<_ArticleImage> createState() => _ArticleImageState();
}

class _ArticleImageState extends State<_ArticleImage> {
  late bool _covered = widget.post.nsfw;

  @override
  Widget build(BuildContext context) {
    final url = widget.post.url!;
    final image = PaperImage(
      url: thumbnailUrl(url, 1280),
      fullUrl: url,
      fit: BoxFit.contain,
      covered: _covered,
      height: _covered ? 180 : null,
      semanticLabel: widget.post.name,
    );
    if (!_covered) return image;
    return Column(
      children: [
        image,
        const SizedBox(height: 8),
        StampButton(
          label: 'Show picture',
          icon: LucideIcons.eye,
          filled: false,
          dense: true,
          onPressed: () => setState(() => _covered = false),
        ),
      ],
    );
  }
}

/// The linked page, as a slip of paper clipped to the article.
class _LinkSlip extends StatelessWidget {
  const _LinkSlip({required this.post});
  final Post post;

  @override
  Widget build(BuildContext context) {
    final paper = context.paper;
    final host = Uri.tryParse(post.url!)?.host.replaceFirst('www.', '') ?? '';
    return Material(
      color: paper.sunken,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: paper.rule),
        borderRadius: BorderRadius.circular(3),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openLink(context, post.url),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              if (post.thumbnailUrl != null) ...[
                PaperImage(
                  url: thumbnailUrl(post.thumbnailUrl!, 256),
                  width: 64,
                  height: 64,
                  covered: post.nsfw,
                ),
                const SizedBox(width: 13),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      host.isEmpty ? 'Link' : host,
                      style: context.type.labelLarge!.copyWith(
                        color: paper.stampBlue,
                      ),
                    ),
                    Text(
                      post.url!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.type.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(LucideIcons.externalLink, size: 17, color: paper.stampBlue),
            ],
          ),
        ),
      ),
    );
  }
}
