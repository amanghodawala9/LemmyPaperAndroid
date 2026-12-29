/// Query values are Lemmy's own spellings, hence the separate [api] field.
enum PostSort {
  hot('Hot', 'Hot'),
  active('Active', 'Active'),
  newest('New', 'New'),
  topDay('TopDay', 'Top today'),
  topWeek('TopWeek', 'Top this week'),
  topMonth('TopMonth', 'Top this month'),
  topYear('TopYear', 'Top this year'),
  topAll('TopAll', 'Top of all time');

  const PostSort(this.api, this.label);
  final String api;
  final String label;
}

enum CommentSort {
  hot('Hot', 'Hot'),
  top('Top', 'Top'),
  newest('New', 'New'),
  oldest('Old', 'Oldest');

  const CommentSort(this.api, this.label);
  final String api;
  final String label;
}

enum ListingType {
  subscribed('Subscribed', 'Subscribed'),
  local('Local', 'Local'),
  all('All', 'All');

  const ListingType(this.api, this.label);
  final String api;
  final String label;
}

enum SearchType {
  posts('Posts', 'Posts'),
  communities('Communities', 'Communities'),
  users('Users', 'People');

  const SearchType(this.api, this.label);
  final String api;
  final String label;
}

enum SubscribedState {
  subscribed('Subscribed'),
  notSubscribed('NotSubscribed'),

  /// Waiting for the remote community to accept.
  pending('Pending');

  const SubscribedState(this.api);
  final String api;

  static SubscribedState parse(Object? value) =>
      values.firstWhere((s) => s.api == value, orElse: () => notSubscribed);
}
