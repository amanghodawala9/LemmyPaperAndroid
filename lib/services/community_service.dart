import '../models/community.dart';
import '../models/enums.dart';
import '../models/json.dart';
import '../models/page_result.dart';
import 'lemmy_client.dart';

class CommunityService {
  const CommunityService(this._client);
  final LemmyClient _client;

  Future<PageResult<CommunityView>> list({
    required ListingType listing,
    int page = 1,
    int limit = 30,
  }) async {
    final json = await _client.get('community/list', {
      'type_': listing.api,
      // Busiest first: the most useful order for browsing and picking.
      'sort': PostSort.topMonth.api,
      'page': page,
      'limit': limit,
    });
    return decode(
      () => PageResult.numbered(
        parseList(json['communities'], CommunityView.fromJson),
        page: page,
        limit: limit,
      ),
    );
  }

  /// [handle] is "name" for local communities, "name@host" for remote ones.
  Future<CommunityView> get(String handle) =>
      _view(_client.get('community', {'name': handle}));

  Future<CommunityView> follow(int id, {required bool follow}) => _view(
    _client.post('community/follow', {'community_id': id, 'follow': follow}),
  );

  Future<CommunityView> _view(Future<Json> response) async {
    final json = await response;
    return decode(() => CommunityView.fromJson(json['community_view'] as Json));
  }
}
