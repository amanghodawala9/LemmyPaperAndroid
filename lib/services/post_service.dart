import 'package:dio/dio.dart';

import '../models/enums.dart';
import '../models/json.dart';
import '../models/page_result.dart';
import '../models/post.dart';
import 'api_exception.dart';
import 'lemmy_client.dart';

class PostService {
  const PostService(this._client);
  final LemmyClient _client;

  Future<PageResult<PostView>> list({
    required ListingType listing,
    required PostSort sort,
    int? communityId,
    String? cursor,
    int limit = 20,
  }) async {
    final json = await _client.get('post/list', {
      'type_': listing.api,
      'sort': sort.api,
      'community_id': communityId,
      'page_cursor': cursor,
      'limit': limit,
    });
    return decode(() {
      final posts = parseList(json['posts'], PostView.fromJson);
      return PageResult(
        posts,
        // An empty page ends the feed even if the server still sends a cursor.
        next: posts.isEmpty ? null : json['next_page'] as String?,
      );
    });
  }

  Future<PostView> get(int id) => _view(_client.get('post', {'id': id}));

  Future<PostView> create({
    required String title,
    required int communityId,
    String? body,
    String? url,
    bool nsfw = false,
  }) => _view(
    _client.post('post', {
      'name': title,
      'community_id': communityId,
      'body': ?body,
      'url': ?url,
      'nsfw': nsfw,
    }),
  );

  Future<PostView> vote(int id, int score) =>
      _view(_client.post('post/like', {'post_id': id, 'score': score}));

  Future<PostView> save(int id, {required bool save}) =>
      _view(_client.put('post/save', {'post_id': id, 'save': save}));

  /// Uploads to the instance's image host and returns the public URL.
  Future<String> uploadImage(String path, String filename) async {
    final json = await _client.post(
      // Absolute, because pict-rs lives outside /api/v3.
      'https://${_client.instance}/pictrs/image',
      FormData.fromMap({
        'images[]': await MultipartFile.fromFile(path, filename: filename),
      }),
    );
    final files = json['files'];
    if (files is! List || files.isEmpty) {
      throw ApiException(
        ApiErrorKind.rejected,
        'The image was not accepted: ${json['msg'] ?? 'no reason given'}.',
      );
    }
    return decode(
      () =>
          'https://${_client.instance}/pictrs/image/${files.first['file'] as String}',
    );
  }

  Future<PostView> _view(Future<Json> response) async {
    final json = await response;
    return decode(() => PostView.fromJson(json['post_view'] as Json));
  }
}
