import 'json.dart';

class Person {
  const Person({
    required this.id,
    required this.name,
    required this.actorId,
    this.displayName,
    this.avatar,
    this.banner,
    this.bio,
    this.local = true,
    this.botAccount = false,
    this.published,
  });

  factory Person.fromJson(Json j) => Person(
    id: j['id'] as int,
    name: j['name'] as String,
    actorId: j['actor_id'] as String? ?? '',
    displayName: j['display_name'] as String?,
    avatar: j['avatar'] as String?,
    banner: j['banner'] as String?,
    bio: j['bio'] as String?,
    local: j['local'] as bool? ?? true,
    botAccount: j['bot_account'] as bool? ?? false,
    published: parseDate(j['published']),
  );

  final int id;
  final String name;
  final String actorId;
  final String? displayName;
  final String? avatar;
  final String? banner;
  final String? bio;
  final bool local;
  final bool botAccount;
  final DateTime? published;

  String get title =>
      (displayName?.trim().isNotEmpty ?? false) ? displayName! : name;

  /// Name the API resolves from this instance: "ruud" or "ruud@other.host".
  String get handle => local ? name : '$name@${hostOf(actorId)}';

  Json toJson() => {
    'id': id,
    'name': name,
    'actor_id': actorId,
    'display_name': displayName,
    'avatar': avatar,
    'banner': banner,
    'bio': bio,
    'local': local,
    'bot_account': botAccount,
    'published': published?.toUtc().toIso8601String(),
  };
}

class PersonView {
  const PersonView({
    required this.person,
    this.postCount = 0,
    this.commentCount = 0,
  });

  factory PersonView.fromJson(Json j) {
    final counts = j['counts'] as Json? ?? const {};
    return PersonView(
      person: Person.fromJson(j['person'] as Json),
      postCount: counts['post_count'] as int? ?? 0,
      commentCount: counts['comment_count'] as int? ?? 0,
    );
  }

  final Person person;
  final int postCount;
  final int commentCount;

  Json toJson() => {
    'person': person.toJson(),
    'counts': {'post_count': postCount, 'comment_count': commentCount},
  };
}
