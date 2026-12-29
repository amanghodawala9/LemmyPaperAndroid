import 'package:lemmy_paper/models/json.dart';

const host = 'paper.test';

Json person(int id, String name) => {
  'id': id,
  'name': name,
  'actor_id': 'https://$host/u/$name',
  'local': true,
  'published': '2024-01-02T03:04:05.678Z',
};

Json community(int id, String name, {String? title}) => {
  'id': id,
  'name': name,
  'title': title ?? name,
  'actor_id': 'https://$host/c/$name',
  'local': true,
};

Json post(
  int id,
  String title, {
  int score = 10,
  int vote = 0,
  bool saved = false,
  Json extra = const {},
}) => {
  'post': {
    'id': id,
    'name': title,
    'ap_id': 'https://$host/post/$id',
    'published': '2026-12-29T08:00:00Z',
    ...extra,
  },
  'creator': person(7, 'ada'),
  'community': community(3, 'gardening', title: 'Gardening'),
  'counts': {'score': score, 'comments': 4},
  'my_vote': vote == 0 ? null : vote,
  'saved': saved,
  'read': false,
};

Json comment(
  int id,
  String path,
  String content, {
  int children = 0,
  int score = 1,
  String author = 'bea',
}) => {
  'comment': {
    'id': id,
    'post_id': 1,
    'content': content,
    'path': path,
    'ap_id': 'https://$host/comment/$id',
    'published': '2026-12-29T09:00:00Z',
  },
  'creator': person(author == 'ada' ? 7 : 8, author),
  'community': community(3, 'gardening'),
  'post': {'name': 'First frost', 'creator_id': 7},
  'counts': {'score': score, 'child_count': children},
};

Json communityView(
  int id,
  String name, {
  String subscribed = 'NotSubscribed',
}) => {
  'community': community(id, name),
  'subscribed': subscribed,
  'counts': {'subscribers': 1234, 'posts': 5, 'comments': 6},
};
