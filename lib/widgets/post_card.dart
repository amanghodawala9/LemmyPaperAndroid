import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../models/post.dart';
import '../providers/overlay_provider.dart';
import '../theme/app_theme.dart';
import '../utils/actions.dart';
import '../utils/format.dart';
import '../utils/navigation.dart';
import 'drop_cap.dart';
import 'paper_card.dart';
import 'paper_image.dart';
import 'photo_print.dart';
import 'ruled_line.dart';
import 'stamps.dart';

/// A post as a newspaper clipping.
class PostCard extends ConsumerWidget {
  const PostCard({
    super.key,
    required this.view,
    this.showCommunity = true,
    this.lead = false,
  });

  final PostView view;
  final bool showCommunity;

  /// The first story of a feed gets a larger headline.
  final bool lead;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = this.view.post.id;
    final view =
        ref.watch(postOverlayProvider.select((m) => m[id])) ?? this.view;
    final post = view.post;
    final type = context.type;
    final paper = context.paper;
    final picture = post.isImage ? (post.thumbnailUrl ?? post.url) : null;
    final thumb = post.isImage ? null : post.thumbnailUrl;
    final teaser = post.body == null || picture != null
        ? ''
        : excerpt(post.body!);
    final host = post.url == null || post.isImage
        ? null
        : Uri.tryParse(post.url!)?.host.replaceFirst('www.', '');

    final headline = Text(
      post.name,
      style: (lead ? type.headlineLarge : type.headlineSmall)!.copyWith(
        color: view.read ? paper.inkFaint : null,
      ),
    );
    // The lead picture runs to the edges of the card. Others are taped on.
    final bleed = lead && picture != null;

    return PaperCard(
      deckled: true,
      seed: id,
      folded: view.saved,
      flat: view.read,
      padding: EdgeInsets.zero,
      onTap: () => openPost(context, id, preview: view),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (bleed)
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppTheme.cornerRadius),
              ),
              child: PaperImage(
                url: thumbnailUrl(picture, 1280),
                height: 250,
                width: double.infinity,
                covered: post.nsfw,
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PostByline(view: view, showCommunity: showCommunity),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          headline,
                          if (host != null && host.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            _Source(host),
                          ],
                        ],
                      ),
                    ),
                    if (thumb != null) ...[
                      const SizedBox(width: 16),
                      PaperImage(
                        url: thumbnailUrl(thumb, 256),
                        width: 92,
                        height: 92,
                        covered: post.nsfw,
                      ),
                    ],
                  ],
                ),
                if (picture != null && !bleed) ...[
                  const SizedBox(height: 18),
                  PhotoPrint(
                    seed: id,
                    child: PaperImage(
                      url: thumbnailUrl(picture, 960),
                      height: 220,
                      width: double.infinity,
                      covered: post.nsfw,
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
                if (teaser.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  if (lead)
                    DropCapText(
                      teaser,
                      maxLines: 5,
                      style: type.bodyLarge!.copyWith(color: paper.inkSoft),
                    )
                  else
                    Text(
                      teaser,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: type.bodyMedium!.copyWith(color: paper.inkSoft),
                    ),
                ],
                const SizedBox(height: 12),
                const RuledLine(),
                PostActions(view: view),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The site a link leads to.
class _Source extends StatelessWidget {
  const _Source(this.host);
  final String host;

  @override
  Widget build(BuildContext context) {
    final blue = context.paper.stampBlue;
    return Row(
      children: [
        Icon(LucideIcons.link2, size: 16, color: blue),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            host,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.type.labelMedium!.copyWith(color: blue),
          ),
        ),
      ],
    );
  }
}

/// Portrait, name and age, with stamps for pinned, locked and sensitive posts.
class PostByline extends StatelessWidget {
  const PostByline({super.key, required this.view, this.showCommunity = true});

  final PostView view;

  /// Names the community; otherwise the author.
  final bool showCommunity;

  @override
  Widget build(BuildContext context) {
    final paper = context.paper;
    final name = showCommunity ? view.community.title : view.creator.title;
    return Row(
      children: [
        Portrait(
          name: name,
          url: showCommunity ? view.community.icon : view.creator.avatar,
          size: 26,
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: name,
                  style: context.type.labelMedium!.copyWith(color: paper.sepia),
                ),
                TextSpan(
                  text: '  ·  ${timeAgo(view.post.published)}',
                  style: context.type.bodySmall,
                ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        PostStamps(post: view.post),
      ],
    );
  }
}

class PostStamps extends StatelessWidget {
  const PostStamps({super.key, required this.post});
  final Post post;

  @override
  Widget build(BuildContext context) {
    final paper = context.paper;
    return Wrap(
      spacing: 6,
      children: [
        if (post.isPinned) StampLabel('Pinned', color: paper.stampBlue),
        if (post.locked) StampLabel('Locked', color: paper.sepia),
        if (post.nsfw) const StampLabel('NSFW'),
      ],
    );
  }
}

/// Vote, comment count and save.
class PostActions extends ConsumerWidget {
  const PostActions({super.key, required this.view});

  final PostView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paper = context.paper;
    final overlay = ref.read(postOverlayProvider.notifier);
    return Row(
      children: [
        Transform.translate(
          offset: const Offset(-12, 0), // Optical alignment with the text edge.
          child: VoteStamps(
            score: view.score,
            myVote: view.myVote,
            onVote: (v) =>
                runAsUser(context, ref, 'vote', () => overlay.vote(view, v)),
          ),
        ),
        const SizedBox(width: 4),
        Icon(LucideIcons.messageSquare, size: 18, color: paper.inkFaint),
        const SizedBox(width: 6),
        Padding(
          padding: AppTheme.stampInset,
          child: Text(
            compactNumber(view.commentCount),
            semanticsLabel: '${view.commentCount} comments',
            style: AppTheme.stamp(paper.inkSoft, size: 13.5),
          ),
        ),
        const Spacer(),
        Transform.translate(
          offset: const Offset(12, 0),
          child: SaveButton(
            saved: view.saved,
            onTap: () => runAsUser(
              context,
              ref,
              'save posts',
              () => overlay.toggleSaved(view),
            ),
          ),
        ),
      ],
    );
  }
}
