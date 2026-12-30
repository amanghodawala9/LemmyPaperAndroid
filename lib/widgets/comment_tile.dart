import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../models/comment.dart';
import '../providers/overlay_provider.dart';
import '../theme/app_theme.dart';
import '../utils/actions.dart';
import '../utils/format.dart';
import '../utils/navigation.dart';
import 'paper_card.dart';
import 'paper_image.dart';
import 'paper_markdown.dart';
import 'stamps.dart';

/// Vertical rules left of a nested reply, like a ledger's margin lines.
class ThreadIndent extends StatelessWidget {
  const ThreadIndent({super.key, required this.depth, required this.child});

  final int depth;
  final Widget child;

  static const _step = 13.0;

  /// Deeper replies stop moving right, so text keeps a readable width.
  static const _maxLevels = 7;

  @override
  Widget build(BuildContext context) {
    final p = context.paper;
    final levels = depth.clamp(0, _maxLevels);
    return CustomPaint(
      painter: _MarginRules(levels, [p.stampRed, p.stampBlue, p.sepia]),
      child: Padding(
        padding: EdgeInsets.only(left: levels * _step),
        child: child,
      ),
    );
  }
}

class _MarginRules extends CustomPainter {
  _MarginRules(this.levels, this.colors);
  final int levels;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < levels; i++) {
      final x = i * ThreadIndent._step + 6;
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        Paint()
          ..strokeWidth = 1
          ..color = colors[i % colors.length].withValues(alpha: 0.45),
      );
    }
  }

  @override
  bool shouldRepaint(_MarginRules old) =>
      old.levels != levels || old.colors.first != colors.first;
}

/// One comment in a thread.
class CommentTile extends ConsumerWidget {
  const CommentTile({
    super.key,
    required this.view,
    required this.depth,
    required this.collapsed,
    required this.hiddenReplies,
    required this.onToggle,
    required this.onReply,
  });

  final CommentView view;
  final int depth;
  final bool collapsed;
  final int hiddenReplies;
  final VoidCallback onToggle;

  /// Null when the post is locked.
  final VoidCallback? onReply;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = this.view.comment.id;
    final view =
        ref.watch(commentOverlayProvider.select((m) => m[id])) ?? this.view;
    final comment = view.comment;
    final paper = context.paper;
    final gone = comment.deleted || comment.removed;
    final overlay = ref.read(commentOverlayProvider.notifier);

    return ThreadIndent(
      depth: depth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: !collapsed,
            hint: collapsed ? 'Unfold thread' : 'Fold thread',
            child: InkWell(
              onTap: onToggle,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          InkWell(
                            onTap: () =>
                                openProfile(context, view.creator.handle),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 48),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Portrait(
                                    name: view.creator.title,
                                    url: view.creator.avatar,
                                    size: 28,
                                  ),
                                  const SizedBox(width: 9),
                                  Flexible(
                                    child: Text(
                                      view.creator.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.type.labelLarge!.copyWith(
                                        color: paper.sepia,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (view.isByPostAuthor)
                            StampLabel('Author', color: paper.stampBlue),
                          if (comment.distinguished) const StampLabel('Mod'),
                          Text(
                            timeAgo(comment.published),
                            style: context.type.bodySmall,
                          ),
                          if (collapsed && hiddenReplies > 0)
                            Text(
                              '+${hiddenReplies == 1 ? '1 reply' : '$hiddenReplies replies'}',
                              style: context.type.labelSmall,
                            ),
                        ],
                      ),
                    ),
                    Icon(
                      collapsed
                          ? LucideIcons.chevronRight
                          : LucideIcons.chevronDown,
                      size: 16,
                      color: paper.inkFaint,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (!collapsed) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: gone
                  ? Text(
                      comment.removed
                          ? 'Removed by a moderator.'
                          : 'Deleted by its author.',
                      style: context.type.bodyMedium!.copyWith(
                        fontStyle: FontStyle.italic,
                        color: paper.inkFaint,
                      ),
                    )
                  : PaperMarkdown(comment.content, small: true),
            ),
            if (gone)
              const SizedBox(height: 12)
            else
              Row(
                children: [
                  Transform.translate(
                    // Optical alignment with the text edge.
                    offset: const Offset(-7, 0),
                    child: VoteStamps(
                      compact: true,
                      score: view.score,
                      myVote: view.myVote,
                      onVote: (v) => runAsUser(
                        context,
                        ref,
                        'vote',
                        () => overlay.vote(view, v),
                      ),
                    ),
                  ),
                  const Spacer(),
                  SaveButton(
                    saved: view.saved,
                    onTap: () => runAsUser(
                      context,
                      ref,
                      'save comments',
                      () => overlay.toggleSaved(view),
                    ),
                  ),
                  if (onReply != null)
                    TextButton.icon(
                      onPressed: onReply,
                      icon: const Icon(LucideIcons.reply, size: 17),
                      label: const Text('Reply'),
                    ),
                ],
              ),
          ],
        ],
      ),
    );
  }
}

/// A comment out of context, in profiles. Opens its post.
class CommentCard extends ConsumerWidget {
  const CommentCard({super.key, required this.view});
  final CommentView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = this.view.comment.id;
    final view =
        ref.watch(commentOverlayProvider.select((m) => m[id])) ?? this.view;
    final overlay = ref.read(commentOverlayProvider.notifier);
    return PaperCard(
      deckled: true,
      seed: id,
      folded: view.saved,
      padding: const EdgeInsets.fromLTRB(16, 13, 16, 2),
      onTap: () => openPost(context, view.comment.postId),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            view.postTitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.type.titleSmall,
          ),
          const SizedBox(height: 3),
          Text(
            '${view.creator.title} in ${view.community.title} · '
            '${timeAgo(view.comment.published)}',
            style: context.type.bodySmall,
          ),
          const SizedBox(height: 8),
          PaperMarkdown(view.comment.content, small: true),
          Row(
            children: [
              Transform.translate(
                offset: const Offset(-10, 0),
                child: VoteStamps(
                  compact: true,
                  score: view.score,
                  myVote: view.myVote,
                  onVote: (v) => runAsUser(
                    context,
                    ref,
                    'vote',
                    () => overlay.vote(view, v),
                  ),
                ),
              ),
              const Spacer(),
              SaveButton(
                saved: view.saved,
                onTap: () => runAsUser(
                  context,
                  ref,
                  'save comments',
                  () => overlay.toggleSaved(view),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
