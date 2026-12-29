import 'enums.dart';
import 'json.dart';

class Community {
  const Community({
    required this.id,
    required this.name,
    required this.title,
    required this.actorId,
    this.description,
    this.icon,
    this.banner,
    this.local = true,
    this.nsfw = false,
    this.modsOnly = false,
  });

  factory Community.fromJson(Json j) => Community(
    id: j['id'] as int,
    name: j['name'] as String,
    title: j['title'] as String? ?? j['name'] as String,
    actorId: j['actor_id'] as String? ?? '',
    description: j['description'] as String?,
    icon: j['icon'] as String?,
    banner: j['banner'] as String?,
    local: j['local'] as bool? ?? true,
    nsfw: j['nsfw'] as bool? ?? false,
    modsOnly: j['posting_restricted_to_mods'] as bool? ?? false,
  );

  final int id;
  final String name;
  final String title;
  final String actorId;
  final String? description;
  final String? icon;
  final String? banner;
  final bool local;
  final bool nsfw;

  /// Only moderators may post here.
  final bool modsOnly;

  String get handle => local ? name : '$name@${hostOf(actorId)}';

  Json toJson() => {
    'id': id,
    'name': name,
    'title': title,
    'actor_id': actorId,
    'description': description,
    'icon': icon,
    'banner': banner,
    'local': local,
    'nsfw': nsfw,
    'posting_restricted_to_mods': modsOnly,
  };
}

class CommunityView {
  const CommunityView({
    required this.community,
    this.subscribed = SubscribedState.notSubscribed,
    this.subscribers = 0,
    this.posts = 0,
    this.comments = 0,
  });

  factory CommunityView.fromJson(Json j) {
    final counts = j['counts'] as Json? ?? const {};
    return CommunityView(
      community: Community.fromJson(j['community'] as Json),
      subscribed: SubscribedState.parse(j['subscribed']),
      subscribers: counts['subscribers'] as int? ?? 0,
      posts: counts['posts'] as int? ?? 0,
      comments: counts['comments'] as int? ?? 0,
    );
  }

  final Community community;
  final SubscribedState subscribed;
  final int subscribers;
  final int posts;
  final int comments;

  /// Pending counts as following: the user has already asked to join.
  bool get isFollowing => subscribed != SubscribedState.notSubscribed;

  CommunityView copyWith({SubscribedState? subscribed}) => CommunityView(
    community: community,
    subscribed: subscribed ?? this.subscribed,
    subscribers: subscribers,
    posts: posts,
    comments: comments,
  );

  Json toJson() => {
    'community': community.toJson(),
    'subscribed': subscribed.api,
    'counts': {
      'subscribers': subscribers,
      'posts': posts,
      'comments': comments,
    },
  };
}
