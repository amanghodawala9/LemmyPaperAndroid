import 'community.dart';
import 'json.dart';
import 'person.dart';

class Post {
  const Post({
    required this.id,
    required this.name,
    required this.apId,
    this.url,
    this.body,
    this.thumbnailUrl,
    this.urlContentType,
    this.published,
    this.updated,
    this.nsfw = false,
    this.locked = false,
    this.deleted = false,
    this.removed = false,
    this.featuredCommunity = false,
    this.featuredLocal = false,
  });

  factory Post.fromJson(Json j) => Post(
    id: j['id'] as int,
    name: j['name'] as String,
    apId: j['ap_id'] as String? ?? '',
    url: j['url'] as String?,
    body: j['body'] as String?,
    thumbnailUrl: j['thumbnail_url'] as String?,
    urlContentType: j['url_content_type'] as String?,
    published: parseDate(j['published']),
    updated: parseDate(j['updated']),
    nsfw: j['nsfw'] as bool? ?? false,
    locked: j['locked'] as bool? ?? false,
    deleted: j['deleted'] as bool? ?? false,
    removed: j['removed'] as bool? ?? false,
    featuredCommunity: j['featured_community'] as bool? ?? false,
    featuredLocal: j['featured_local'] as bool? ?? false,
  );

  final int id;
  final String name;

  /// Canonical link on the post's home instance.
  final String apId;
  final String? url;
  final String? body;
  final String? thumbnailUrl;
  final String? urlContentType;
  final DateTime? published;
  final DateTime? updated;
  final bool nsfw;
  final bool locked;
  final bool deleted;
  final bool removed;
  final bool featuredCommunity;
  final bool featuredLocal;

  bool get isPinned => featuredCommunity || featuredLocal;

  /// The server reports a content type for most links. Older posts lack one,
  /// so fall back to the file extension.
  bool get isImage {
    if (url == null) return false;
    final type = urlContentType;
    if (type != null) return type.startsWith('image/');
    final path = Uri.tryParse(url!)?.path.toLowerCase() ?? '';
    return RegExp(r'\.(jpe?g|png|gif|webp|avif)$').hasMatch(path);
  }

  Json toJson() => {
    'id': id,
    'name': name,
    'ap_id': apId,
    'url': url,
    'body': body,
    'thumbnail_url': thumbnailUrl,
    'url_content_type': urlContentType,
    'published': published?.toUtc().toIso8601String(),
    'updated': updated?.toUtc().toIso8601String(),
    'nsfw': nsfw,
    'locked': locked,
    'deleted': deleted,
    'removed': removed,
    'featured_community': featuredCommunity,
    'featured_local': featuredLocal,
  };
}

/// A post with its author, community, counts and the reader's own marks.
class PostView {
  const PostView({
    required this.post,
    required this.creator,
    required this.community,
    this.score = 0,
    this.commentCount = 0,
    this.myVote = 0,
    this.saved = false,
    this.read = false,
  });

  factory PostView.fromJson(Json j) {
    final counts = j['counts'] as Json? ?? const {};
    return PostView(
      post: Post.fromJson(j['post'] as Json),
      creator: Person.fromJson(j['creator'] as Json),
      community: Community.fromJson(j['community'] as Json),
      score: counts['score'] as int? ?? 0,
      commentCount: counts['comments'] as int? ?? 0,
      myVote: j['my_vote'] as int? ?? 0,
      saved: j['saved'] as bool? ?? false,
      read: j['read'] as bool? ?? false,
    );
  }

  final Post post;
  final Person creator;
  final Community community;
  final int score;
  final int commentCount;
  final int myVote;
  final bool saved;
  final bool read;

  PostView copyWith({int? commentCount, bool? saved, bool? read}) =>
      _with(commentCount: commentCount, saved: saved, read: read);

  /// Applies a vote of 1, 0 or -1 and moves the score by the difference.
  PostView withVote(int vote) =>
      _with(myVote: vote, score: score + vote - myVote);

  PostView _with({
    int? score,
    int? commentCount,
    int? myVote,
    bool? saved,
    bool? read,
  }) => PostView(
    post: post,
    creator: creator,
    community: community,
    score: score ?? this.score,
    commentCount: commentCount ?? this.commentCount,
    myVote: myVote ?? this.myVote,
    saved: saved ?? this.saved,
    read: read ?? this.read,
  );

  Json toJson() => {
    'post': post.toJson(),
    'creator': creator.toJson(),
    'community': community.toJson(),
    'counts': {'score': score, 'comments': commentCount},
    'my_vote': myVote,
    'saved': saved,
    'read': read,
  };
}
