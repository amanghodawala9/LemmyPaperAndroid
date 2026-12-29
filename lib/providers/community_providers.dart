import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/community.dart';
import '../models/enums.dart';
import '../models/json.dart';
import '../models/page_result.dart';
import '../services/lemmy_api.dart';
import 'fetch.dart';
import 'overlay_provider.dart';
import 'paged_notifier.dart';
import 'session_provider.dart';

class CommunityListNotifier extends PagedNotifier<CommunityView> {
  CommunityListNotifier(this.listing);
  final ListingType listing;

  @override
  Future<PageResult<CommunityView>> fetchPage(LemmyApi api, String? cursor) =>
      api.communities.list(listing: listing, page: int.parse(cursor ?? '1'));

  @override
  Object keyOf(CommunityView item) => item.community.id;

  @override
  String get cacheKey => 'communities/${listing.api}';

  @override
  Json encode(CommunityView item) => item.toJson();

  @override
  CommunityView decodeItem(Json json) => CommunityView.fromJson(json);

  @override
  void onFresh(List<CommunityView> items) => ref
      .read(communityOverlayProvider.notifier)
      .forget(items.map((c) => c.community.id));
}

final communityListProvider = AsyncNotifierProvider.autoDispose
    .family<CommunityListNotifier, PagedState<CommunityView>, ListingType>(
      CommunityListNotifier.new,
    );

/// One community by handle ("name" or "name@host").
final communityProvider = FutureProvider.autoDispose
    .family<CommunityView, String>((ref, handle) async {
      final api = ref.watch(apiProvider);
      final fetched = await fetchOrCached(
        ref,
        key: 'community/$handle',
        fetch: () => api.communities.get(handle),
        encode: (v) => v.toJson(),
        decode: (json) => CommunityView.fromJson(json as Json),
      );
      if (fetched.storedAt == null && ref.mounted) {
        ref.read(communityOverlayProvider.notifier).forget([
          fetched.value.community.id,
        ]);
      }
      return fetched.value;
    });
