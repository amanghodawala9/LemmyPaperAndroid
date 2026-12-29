import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/community.dart';
import '../models/enums.dart';
import '../models/page_result.dart';
import '../models/person.dart';
import '../models/post.dart';
import '../services/lemmy_api.dart';
import 'paged_notifier.dart';

typedef SearchQuery = ({String text, SearchType type});

/// Rows are [PostView], [CommunityView] or [PersonView], as the type asks.
class SearchNotifier extends PagedNotifier<Object> {
  SearchNotifier(this.query);
  final SearchQuery query;

  @override
  Future<PageResult<Object>> fetchPage(LemmyApi api, String? cursor) {
    final page = int.parse(cursor ?? '1');
    return switch (query.type) {
      SearchType.posts => api.search.posts(query.text, page: page),
      SearchType.communities => api.search.communities(query.text, page: page),
      SearchType.users => api.search.users(query.text, page: page),
    };
  }

  @override
  Object keyOf(Object item) => switch (item) {
    PostView(:final post) => post.id,
    CommunityView(:final community) => community.id,
    PersonView(:final person) => person.id,
    _ => item,
  };
}

final searchProvider = AsyncNotifierProvider.autoDispose
    .family<SearchNotifier, PagedState<Object>, SearchQuery>(
      SearchNotifier.new,
    );
