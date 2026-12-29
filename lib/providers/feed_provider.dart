import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/enums.dart';
import '../models/json.dart';
import '../models/page_result.dart';
import '../models/post.dart';
import '../services/lemmy_api.dart';
import 'overlay_provider.dart';
import 'paged_notifier.dart';

/// What a feed shows. A record, so equal queries share one provider.
typedef FeedQuery = ({ListingType listing, PostSort sort, int? communityId});

class FeedNotifier extends PagedNotifier<PostView> {
  FeedNotifier(this.query);
  final FeedQuery query;

  @override
  Future<PageResult<PostView>> fetchPage(LemmyApi api, String? cursor) =>
      api.posts.list(
        listing: query.listing,
        sort: query.sort,
        communityId: query.communityId,
        cursor: cursor,
      );

  @override
  Object keyOf(PostView item) => item.post.id;

  @override
  String get cacheKey =>
      'feed/${query.listing.api}/${query.sort.api}/${query.communityId ?? ''}';

  @override
  Json encode(PostView item) => item.toJson();

  @override
  PostView decodeItem(Json json) => PostView.fromJson(json);

  @override
  void onFresh(List<PostView> items) => ref
      .read(postOverlayProvider.notifier)
      .forget(items.map((p) => p.post.id));
}

final feedProvider = AsyncNotifierProvider.autoDispose
    .family<FeedNotifier, PagedState<PostView>, FeedQuery>(FeedNotifier.new);
