import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/comment.dart';
import '../models/enums.dart';
import '../models/json.dart';
import '../models/post.dart';
import '../services/api_exception.dart';
import 'fetch.dart';
import 'overlay_provider.dart';
import 'session_provider.dart';

final postDetailProvider = FutureProvider.autoDispose.family<PostView, int>((
  ref,
  id,
) async {
  final api = ref.watch(apiProvider);
  final fetched = await fetchOrCached(
    ref,
    key: 'post/$id',
    fetch: () => api.posts.get(id),
    encode: (v) => v.toJson(),
    decode: (json) => PostView.fromJson(json as Json),
  );
  if (fetched.storedAt == null && ref.mounted) {
    ref.read(postOverlayProvider.notifier).forget([id]);
  }
  return fetched.value;
});

typedef CommentsQuery = ({int postId, CommentSort sort});

class CommentsState {
  const CommentsState({
    required this.comments,
    this.collapsed = const {},
    this.exhausted = const {},
    this.loadingBranches = const {},
    this.storedAt,
  });

  final List<CommentView> comments;
  final Set<int> collapsed;
  final Set<int> exhausted;
  final Set<int> loadingBranches;
  final DateTime? storedAt;

  CommentsState copyWith({
    List<CommentView>? comments,
    Set<int>? collapsed,
    Set<int>? exhausted,
    Set<int>? loadingBranches,
  }) => CommentsState(
    comments: comments ?? this.comments,
    collapsed: collapsed ?? this.collapsed,
    exhausted: exhausted ?? this.exhausted,
    loadingBranches: loadingBranches ?? this.loadingBranches,
    storedAt: storedAt,
  );
}

class CommentsNotifier extends AsyncNotifier<CommentsState> {
  CommentsNotifier(this.query);
  final CommentsQuery query;

  @override
  Future<CommentsState> build() async {
    final api = ref.watch(apiProvider);
    final fetched = await fetchOrCached(
      ref,
      key: 'comments/${query.postId}/${query.sort.api}',
      fetch: () => api.comments.list(postId: query.postId, sort: query.sort),
      encode: (list) => [for (final c in list) c.toJson()],
      decode: (json) => parseList(json, CommentView.fromJson),
    );
    if (fetched.storedAt == null) _forget(fetched.value);
    return CommentsState(comments: fetched.value, storedAt: fetched.storedAt);
  }

  void _forget(List<CommentView> fresh) {
    if (!ref.mounted) return;
    ref
        .read(commentOverlayProvider.notifier)
        .forget(fresh.map((c) => c.comment.id));
  }

  void toggleCollapsed(int id) {
    final s = state.value;
    if (s == null) return;
    final next = {...s.collapsed};
    if (!next.remove(id)) next.add(id);
    state = AsyncData(s.copyWith(collapsed: next));
  }

  /// Fetches the replies missing under [parentId]. Throws [ApiException].
  Future<void> loadBranch(int parentId) async {
    final before = state.value;
    if (before == null || before.loadingBranches.contains(parentId)) return;
    state = AsyncData(
      before.copyWith(loadingBranches: {...before.loadingBranches, parentId}),
    );
    List<CommentView>? branch;
    try {
      branch = await ref
          .read(apiProvider)
          .comments
          .list(postId: query.postId, sort: query.sort, parentId: parentId);
      _forget(branch);
    } finally {
      // Read the state again: the reader may have folded threads meanwhile.
      final now = ref.mounted ? state.value : null;
      if (now != null) {
        final fresh = {
          for (final c in branch ?? const <CommentView>[]) c.comment.id: c,
        };
        state = AsyncData(
          now.copyWith(
            comments: [
              for (final c in now.comments) fresh.remove(c.comment.id) ?? c,
              ...fresh.values,
            ],
            exhausted: branch == null ? null : {...now.exhausted, parentId},
            loadingBranches: {...now.loadingBranches}..remove(parentId),
          ),
        );
      }
    }
  }

  /// Puts a comment the reader just wrote at the top of its level.
  void insert(CommentView view) {
    final s = state.value;
    if (s == null) return;
    final ancestors = view.comment.ancestors.toSet();
    state = AsyncData(
      s.copyWith(
        comments: [
          view,
          for (final c in s.comments)
            ancestors.contains(c.comment.id)
                ? c.copyWith(childCount: c.childCount + 1)
                : c,
        ],
        collapsed: s.collapsed.difference(ancestors),
      ),
    );
  }
}

final commentsProvider = AsyncNotifierProvider.autoDispose
    .family<CommentsNotifier, CommentsState, CommentsQuery>(
      CommentsNotifier.new,
    );
