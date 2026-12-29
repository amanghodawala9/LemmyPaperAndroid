import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../models/post.dart';
import '../providers/overlay_provider.dart';
import '../theme/app_theme.dart';
import '../utils/actions.dart';
import '../utils/format.dart';
import '../utils/navigation.dart';
import 'paper_card.dart';
import 'paper_image.dart';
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

    return PaperCard(
      deckled: true,
      seed: id,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      onTap: () => openPost(context, id, preview: view),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PostByline(view: view, showCommunity: showCommunity),
          const SizedBox(height: 7),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.name,
                      style: (lead ? type.headlineMedium : type.titleLarge)!
                          .copyWith(color: view.read ? paper.inkSoft : null),
                    ),
                    if (host != null && host.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Icon(
                            LucideIcons.link2,
                            size: 14,
                            color: paper.stampBlue,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              host,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: type.bodySmall!.copyWith(
                                color: paper.stampBlue,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (thumb != null) ...[
                const SizedBox(width: 14),
                PaperImage(
                  url: thumbnailUrl(thumb, 256),
                  width: 84,
                  height: 84,
                  covered: post.nsfw,
                ),
              ],
            ],
          ),
          if (picture != null) ...[
            const SizedBox(height: 11),
            PaperImage(
              url: thumbnailUrl(picture, 960),
              height: 230,
              width: double.infinity,
              covered: post.nsfw,
            ),
          ],
          if (teaser.isNotEmpty) ...[
            const SizedBox(height: 7),
            Text(
              teaser,
              maxLines: lead ? 4 : 3,
              overflow: TextOverflow.ellipsis,
              style: type.bodyMedium!.copyWith(color: paper.inkSoft),
            ),
          ],
          const SizedBox(height: 11),
          const RuledLine(),
          PostActions(view: view),
        ],
      ),
    );
  }
}

/// "community · 3h", with stamps for pinned, locked and sensitive posts.
class PostByline extends StatelessWidget {
  const PostByline({
    super.key,
    required this.view,
    this.showCommunity = true,
    this.showAuthor = false,
    this.linked = false,
  });

  final PostView view;
  final bool showCommunity;
  final bool showAuthor;

  /// Makes the names tappable. Off in cards, where the whole card is a target.
  final bool linked;

  @override
  Widget build(BuildContext context) {
    final paper = context.paper;
    final small = context.type.bodySmall!;
    Widget name(String text, VoidCallback onTap) {
      final label = Text(
        text,
        style: context.type.labelMedium!.copyWith(color: paper.sepia),
      );
      if (!linked) return label;
      return InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: label,
        ),
      );
    }

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 7,
      runSpacing: 4,
      children: [
        if (showCommunity)
          name(
            view.community.title,
            () => openCommunity(context, view.community.handle),
          ),
        if (showAuthor || !showCommunity)
          name(
            showCommunity ? 'by ${view.creator.title}' : view.creator.title,
            () => openProfile(context, view.creator.handle),
          ),
        Text(timeAgo(view.post.published), style: small),
        if (view.post.updated != null && linked) Text('edited', style: small),
        if (view.post.isPinned) StampLabel('Pinned', color: paper.stampBlue),
        if (view.post.locked) StampLabel('Locked', color: paper.sepia),
        if (view.post.nsfw) const StampLabel('NSFW'),
      ],
    );
  }
}

/// Vote, comment count and save.
class PostActions extends ConsumerWidget {
  const PostActions({super.key, required this.view, this.trailing});

  final PostView view;
  final Widget? trailing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paper = context.paper;
    final overlay = ref.read(postOverlayProvider.notifier);
    return Row(
      children: [
        Transform.translate(
          offset: const Offset(-10, 0), // Optical alignment with the text edge.
          child: VoteStamps(
            score: view.score,
            myVote: view.myVote,
            onVote: (v) =>
                runAsUser(context, ref, 'vote', () => overlay.vote(view, v)),
          ),
        ),
        const SizedBox(width: 4),
        Icon(LucideIcons.messageSquare, size: 17, color: paper.inkFaint),
        const SizedBox(width: 6),
        Text(
          compactNumber(view.commentCount),
          semanticsLabel: '${view.commentCount} comments',
          style: AppTheme.stamp(paper.inkSoft, size: 13.5),
        ),
        const Spacer(),
        ?trailing,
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
