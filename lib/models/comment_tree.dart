import 'comment.dart';

/// One line of the rendered thread.
sealed class ThreadRow {
  const ThreadRow(this.depth);

  /// 0 for top-level comments.
  final int depth;
}

class CommentRow extends ThreadRow {
  const CommentRow(
    this.view,
    super.depth, {
    required this.collapsed,
    required this.hiddenReplies,
  });

  final CommentView view;
  final bool collapsed;

  /// Replies folded away when [collapsed], including ones not yet loaded.
  final int hiddenReplies;
}

/// Stands in for replies the server has but did not send.
class MoreRepliesRow extends ThreadRow {
  const MoreRepliesRow(this.parentId, this.count, super.depth);

  final int parentId;
  final int count;
}

/// Turns Lemmy's flat comment list into rows, parents before children.
///
/// Siblings keep the order the server sent, which is the chosen sort. Rows are
/// flat so the screen can build them lazily however large the thread is.
List<ThreadRow> buildThread(
  List<CommentView> comments, {
  Set<int> collapsed = const {},

  /// Branches already fetched in full. Anything still missing there is hidden
  /// from this reader (a blocked author, say), so do not offer to load it.
  Set<int> exhausted = const {},
}) {
  final ids = {for (final c in comments) c.comment.id};
  final children = <int, List<CommentView>>{};
  for (final c in comments) {
    // If the direct parent is missing, hang off the nearest one present.
    final parent = c.comment.ancestors.firstWhere(
      ids.contains,
      orElse: () => 0,
    );
    (children[parent] ??= []).add(c);
  }

  final rows = <ThreadRow>[];
  void visit(CommentView view, int depth) {
    final id = view.comment.id;
    final replies = children[id] ?? const [];
    final isCollapsed = collapsed.contains(id);
    rows.add(
      CommentRow(
        view,
        depth,
        collapsed: isCollapsed,
        hiddenReplies: isCollapsed ? view.childCount : 0,
      ),
    );
    if (isCollapsed) return;
    for (final reply in replies) {
      visit(reply, depth + 1);
    }
    // childCount covers all descendants. Subtracting each loaded reply and its
    // own childCount leaves only what is missing directly under this comment,
    // so a gap is reported once and not again by every ancestor.
    final accounted = replies.fold(0, (sum, r) => sum + 1 + r.childCount);
    final missing = view.childCount - accounted;
    if (missing > 0 && !exhausted.contains(id)) {
      rows.add(MoreRepliesRow(id, missing, depth + 1));
    }
  }

  for (final root in children[0] ?? const <CommentView>[]) {
    visit(root, 0);
  }
  return rows;
}
