import '../models/community.dart';
import '../models/enums.dart';
import '../models/page_result.dart';
import '../models/json.dart';
import '../models/person.dart';
import '../models/post.dart';
import 'lemmy_client.dart';

class SearchService {
  const SearchService(this._client);
  final LemmyClient _client;

  Future<PageResult<PostView>> posts(String query, {int page = 1}) =>
      _search(query, SearchType.posts, page, PostView.fromJson);

  Future<PageResult<CommunityView>> communities(String query, {int page = 1}) =>
      _search(query, SearchType.communities, page, CommunityView.fromJson);

  Future<PageResult<PersonView>> users(String query, {int page = 1}) =>
      _search(query, SearchType.users, page, PersonView.fromJson);

  Future<PageResult<T>> _search<T>(
    String query,
    SearchType type,
    int page,
    T Function(Json) fromJson, {
    int limit = 20,
  }) async {
    final json = await _client.get('search', {
      'q': query,
      'type_': type.api,
      'listing_type': ListingType.all.api,
      'sort': PostSort.topAll.api,
      'page': page,
      'limit': limit,
    });
    return decode(
      () => PageResult.numbered(
        parseList(json[type.name], fromJson),
        page: page,
        limit: limit,
      ),
    );
  }
}
