import '../models/comment.dart';
import '../models/json.dart';
import '../models/person.dart';
import '../models/post.dart';
import 'lemmy_client.dart';

/// A person with one page of what they wrote, or of what they saved.
class UserPage {
  const UserPage({
    required this.view,
    required this.posts,
    required this.comments,
  });

  final PersonView view;
  final List<PostView> posts;
  final List<CommentView> comments;
}

class UserService {
  const UserService(this._client);
  final LemmyClient _client;

  /// [handle] is "name" or "name@host". [savedOnly] works only for yourself.
  /// [limit] applies to posts and comments separately.
  Future<UserPage> get(
    String handle, {
    int page = 1,
    int limit = 20,
    bool savedOnly = false,
  }) async {
    final json = await _client.get('user', {
      'username': handle,
      'sort': 'New',
      'page': page,
      'limit': limit,
      if (savedOnly) 'saved_only': true,
    });
    return decode(
      () => UserPage(
        view: PersonView.fromJson(json['person_view'] as Json),
        posts: parseList(json['posts'], PostView.fromJson),
        comments: parseList(json['comments'], CommentView.fromJson),
      ),
    );
  }
}
