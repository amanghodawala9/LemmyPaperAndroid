import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/comment.dart';
import '../models/json.dart';
import '../models/page_result.dart';
import '../models/person.dart';
import '../models/post.dart';
import '../services/lemmy_api.dart';
import 'fetch.dart';
import 'paged_notifier.dart';
import 'session_provider.dart';

final personProvider = FutureProvider.autoDispose.family<PersonView, String>((
  ref,
  handle,
) async {
  final api = ref.watch(apiProvider);
  final fetched = await fetchOrCached(
    ref,
    key: 'user/$handle',
    fetch: () async => (await api.users.get(handle, limit: 1)).view,
    encode: (v) => v.toJson(),
    decode: (json) => PersonView.fromJson(json as Json),
  );
  return fetched.value;
});

enum UserSection {
  posts('Posts'),
  comments('Comments'),
  saved('Saved');

  const UserSection(this.label);
  final String label;
}

typedef UserContentQuery = ({String handle, UserSection section});

/// Rows are [PostView] or [CommentView]. Saved mixes both, posts first within
/// each page because the server does not say when something was saved.
class UserContentNotifier extends PagedNotifier<Object> {
  UserContentNotifier(this.query);
  final UserContentQuery query;

  static const _limit = 20;

  @override
  Future<PageResult<Object>> fetchPage(LemmyApi api, String? cursor) async {
    final number = int.parse(cursor ?? '1');
    final page = await api.users.get(
      query.handle,
      page: number,
      limit: _limit,
      savedOnly: query.section == UserSection.saved,
    );
    final (items, more) = switch (query.section) {
      UserSection.posts => (page.posts, page.posts.length >= _limit),
      UserSection.comments => (page.comments, page.comments.length >= _limit),
      UserSection.saved => (
        <Object>[...page.posts, ...page.comments],
        page.posts.length >= _limit || page.comments.length >= _limit,
      ),
    };
    return PageResult<Object>(items, next: more ? '${number + 1}' : null);
  }

  @override
  Object keyOf(Object item) => switch (item) {
    PostView(:final post) => 'p${post.id}',
    CommentView(:final comment) => 'c${comment.id}',
    _ => item,
  };

  @override
  String get cacheKey => 'user/${query.handle}/${query.section.name}';

  @override
  Json encode(Object item) => switch (item) {
    PostView() => item.toJson(),
    CommentView() => item.toJson(),
    _ => throw ArgumentError.value(item),
  };

  @override
  Object decodeItem(Json json) => json.containsKey('comment')
      ? CommentView.fromJson(json)
      : PostView.fromJson(json);
}

final userContentProvider = AsyncNotifierProvider.autoDispose
    .family<UserContentNotifier, PagedState<Object>, UserContentQuery>(
      UserContentNotifier.new,
    );
