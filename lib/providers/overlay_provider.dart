import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/comment.dart';
import '../models/community.dart';
import '../models/enums.dart';
import '../models/post.dart';
import '../services/api_exception.dart';
import '../services/lemmy_api.dart';
import 'session_provider.dart';

/// Newer versions of items that lists already hold, by id.
///
/// The same post can be on screen in the feed, a profile and its own page.
/// Instead of patching each list, a vote or save lands here, and every widget
/// shows `overlay[id] ?? the copy it was given`.
abstract class OverlayNotifier<T> extends Notifier<Map<int, T>> {
  /// Number of the latest change per item, to ignore late replies.
  final _latest = <int, int>{};

  /// What the server last agreed to, for items with a change in flight.
  final _confirmed = <int, T>{};

  int idOf(T item);

  @override
  Map<int, T> build() {
    ref.watch(apiProvider); // Ids belong to one instance: start over on switch.
    _latest.clear();
    _confirmed.clear();
    return {};
  }

  /// Shows [optimistic] now, then the server's answer. If the server says no,
  /// puts the last confirmed version back and rethrows.
  Future<void> change({
    required T current,
    required T optimistic,
    required Future<T> Function(LemmyApi api) send,
  }) async {
    final api = ref.read(apiProvider);
    final id = idOf(current);
    final turn = _latest[id] = (_latest[id] ?? 0) + 1;
    _confirmed.putIfAbsent(id, () => current);
    state = {...state, id: optimistic};

    bool sameSession() => ref.mounted && identical(ref.read(apiProvider), api);
    try {
      final result = await send(api);
      if (!sameSession()) return;
      if (_latest[id] == turn) {
        _confirmed.remove(id);
        state = {...state, id: result};
      } else {
        _confirmed[id] = result;
      }
    } on ApiException {
      if (!sameSession()) return;
      if (_latest[id] == turn) {
        state = {...state, id: _confirmed.remove(id) as T};
      }
      rethrow;
    }
  }

  void put(T item) => state = {...state, idOf(item): item};

  /// Drops entries that freshly loaded rows replace, except unsettled ones.
  void forget(Iterable<int> ids) {
    final stale = ids.where((id) => !_confirmed.containsKey(id)).toSet();
    if (!stale.any(state.containsKey)) return;
    state = {
      for (final MapEntry(:key, :value) in state.entries)
        if (!stale.contains(key)) key: value,
    };
  }
}

class PostOverlay extends OverlayNotifier<PostView> {
  @override
  int idOf(PostView item) => item.post.id;

  Future<void> vote(PostView view, int vote) => change(
    current: view,
    optimistic: view.withVote(vote),
    send: (api) => api.posts.vote(view.post.id, vote),
  );

  Future<void> toggleSaved(PostView view) => change(
    current: view,
    optimistic: view.copyWith(saved: !view.saved),
    send: (api) => api.posts.save(view.post.id, save: !view.saved),
  );
}

class CommentOverlay extends OverlayNotifier<CommentView> {
  @override
  int idOf(CommentView item) => item.comment.id;

  Future<void> vote(CommentView view, int vote) => change(
    current: view,
    optimistic: view.withVote(vote),
    send: (api) => api.comments.vote(view.comment.id, vote),
  );

  Future<void> toggleSaved(CommentView view) => change(
    current: view,
    optimistic: view.copyWith(saved: !view.saved),
    send: (api) => api.comments.save(view.comment.id, save: !view.saved),
  );
}

class CommunityOverlay extends OverlayNotifier<CommunityView> {
  @override
  int idOf(CommunityView item) => item.community.id;

  Future<void> toggleFollow(CommunityView view) => change(
    current: view,
    optimistic: view.copyWith(
      subscribed: view.isFollowing
          ? SubscribedState.notSubscribed
          : SubscribedState.pending,
    ),
    send: (api) =>
        api.communities.follow(view.community.id, follow: !view.isFollowing),
  );
}

final postOverlayProvider = NotifierProvider<PostOverlay, Map<int, PostView>>(
  PostOverlay.new,
);
final commentOverlayProvider =
    NotifierProvider<CommentOverlay, Map<int, CommentView>>(CommentOverlay.new);
final communityOverlayProvider =
    NotifierProvider<CommunityOverlay, Map<int, CommunityView>>(
      CommunityOverlay.new,
    );
