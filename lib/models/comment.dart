import 'community.dart';
import 'json.dart';
import 'person.dart';

class Comment {
  const Comment({
    required this.id,
    required this.postId,
    required this.content,
    required this.path,
    required this.apId,
    this.published,
    this.updated,
    this.deleted = false,
    this.removed = false,
    this.distinguished = false,
  });

  factory Comment.fromJson(Json j) => Comment(
    id: j['id'] as int,
    postId: j['post_id'] as int,
    content: j['content'] as String? ?? '',
    path: j['path'] as String,
    apId: j['ap_id'] as String? ?? '',
    published: parseDate(j['published']),
    updated: parseDate(j['updated']),
    deleted: j['deleted'] as bool? ?? false,
    removed: j['removed'] as bool? ?? false,
    distinguished: j['distinguished'] as bool? ?? false,
  );

  final int id;
  final int postId;
  final String content;

  /// Ancestry as dotted ids from the root: "0.12.45" is comment 45, a reply
  /// to 12.
  final String path;
  final String apId;
  final DateTime? published;
  final DateTime? updated;
  final bool deleted;
  final bool removed;
  final bool distinguished;

  /// Ancestor ids, nearest first, without the "0" root.
  Iterable<int> get ancestors {
    final parts = path.split('.');
    return parts
        .sublist(0, parts.length - 1)
        .reversed
        .map(int.parse)
        .where((id) => id != 0);
  }

  Json toJson() => {
    'id': id,
    'post_id': postId,
    'content': content,
    'path': path,
    'ap_id': apId,
    'published': published?.toUtc().toIso8601String(),
    'updated': updated?.toUtc().toIso8601String(),
    'deleted': deleted,
    'removed': removed,
    'distinguished': distinguished,
  };
}

class CommentView {
  const CommentView({
    required this.comment,
    required this.creator,
    required this.community,
    required this.postTitle,
    required this.postCreatorId,
    this.score = 0,
    this.childCount = 0,
    this.myVote = 0,
    this.saved = false,
  });

  factory CommentView.fromJson(Json j) {
    final counts = j['counts'] as Json? ?? const {};
    final post = j['post'] as Json? ?? const {};
    return CommentView(
      comment: Comment.fromJson(j['comment'] as Json),
      creator: Person.fromJson(j['creator'] as Json),
      community: Community.fromJson(j['community'] as Json),
      postTitle: post['name'] as String? ?? '',
      postCreatorId: post['creator_id'] as int? ?? 0,
      score: counts['score'] as int? ?? 0,
      childCount: counts['child_count'] as int? ?? 0,
      myVote: j['my_vote'] as int? ?? 0,
      saved: j['saved'] as bool? ?? false,
    );
  }

  final Comment comment;
  final Person creator;
  final Community community;
  final String postTitle;
  final int postCreatorId;
  final int score;

  /// All descendants on the server, whether or not they were sent.
  final int childCount;
  final int myVote;
  final bool saved;

  bool get isByPostAuthor => creator.id == postCreatorId;

  CommentView copyWith({bool? saved, int? childCount}) =>
      _with(saved: saved, childCount: childCount);

  CommentView withVote(int vote) =>
      _with(myVote: vote, score: score + vote - myVote);

  CommentView _with({int? score, int? childCount, int? myVote, bool? saved}) =>
      CommentView(
        comment: comment,
        creator: creator,
        community: community,
        postTitle: postTitle,
        postCreatorId: postCreatorId,
        score: score ?? this.score,
        childCount: childCount ?? this.childCount,
        myVote: myVote ?? this.myVote,
        saved: saved ?? this.saved,
      );

  Json toJson() => {
    'comment': comment.toJson(),
    'creator': creator.toJson(),
    'community': community.toJson(),
    'post': {'name': postTitle, 'creator_id': postCreatorId},
    'counts': {'score': score, 'child_count': childCount},
    'my_vote': myVote,
    'saved': saved,
  };
}
