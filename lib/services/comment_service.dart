import '../models/comment.dart';
import '../models/enums.dart';
import '../models/json.dart';
import 'lemmy_client.dart';

class CommentService {
  const CommentService(this._client);
  final LemmyClient _client;

  static const _maxDepth = 8;

  /// Comments for a post, or for one branch when [parentId] is set.
  ///
  /// With max_depth the server ignores paging and returns up to 300 comments.
  /// Whatever it left out is fetched branch by branch through [parentId].
  Future<List<CommentView>> list({
    required int postId,
    required CommentSort sort,
    int? parentId,
  }) async {
    final json = await _client.get('comment/list', {
      'post_id': postId,
      'parent_id': parentId,
      'type_': ListingType.all.api,
      'sort': sort.api,
      'max_depth': _maxDepth,
    });
    return decode(() => parseList(json['comments'], CommentView.fromJson));
  }

  Future<CommentView> create({
    required int postId,
    required String content,
    int? parentId,
  }) => _view(
    _client.post('comment', {
      'post_id': postId,
      'content': content,
      'parent_id': ?parentId,
    }),
  );

  Future<CommentView> vote(int id, int score) =>
      _view(_client.post('comment/like', {'comment_id': id, 'score': score}));

  Future<CommentView> save(int id, {required bool save}) =>
      _view(_client.put('comment/save', {'comment_id': id, 'save': save}));

  Future<CommentView> _view(Future<Json> response) async {
    final json = await response;
    return decode(() => CommentView.fromJson(json['comment_view'] as Json));
  }
}
