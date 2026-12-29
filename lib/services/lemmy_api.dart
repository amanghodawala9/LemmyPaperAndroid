import '../models/account.dart';
import 'auth_service.dart';
import 'comment_service.dart';
import 'community_service.dart';
import 'lemmy_client.dart';
import 'post_service.dart';
import 'search_service.dart';
import 'user_service.dart';

/// Every service, bound to one account.
class LemmyApi {
  LemmyApi(this.account, LemmyClient client)
    : auth = AuthService(client),
      posts = PostService(client),
      comments = CommentService(client),
      communities = CommunityService(client),
      search = SearchService(client),
      users = UserService(client);

  final Account account;
  final AuthService auth;
  final PostService posts;
  final CommentService comments;
  final CommunityService communities;
  final SearchService search;
  final UserService users;
}
