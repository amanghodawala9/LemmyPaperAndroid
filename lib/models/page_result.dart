/// One page of results. [next] is an opaque cursor, or null on the last page.
class PageResult<T> {
  const PageResult(this.items, {this.next});

  /// For endpoints that count pages: a short page is taken to be the last.
  factory PageResult.numbered(
    List<T> items, {
    required int page,
    required int limit,
  }) => PageResult(items, next: items.length < limit ? null : '${page + 1}');

  final List<T> items;
  final String? next;
}
