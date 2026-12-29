import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/json.dart';
import '../models/page_result.dart';
import '../services/api_exception.dart';
import '../services/lemmy_api.dart';
import 'fetch.dart';
import 'session_provider.dart';

class PagedState<T> {
  const PagedState({
    required this.items,
    this.next,
    this.loadingMore = false,
    this.moreError,
    this.storedAt,
  });

  final List<T> items;
  final String? next;
  final bool loadingMore;

  /// Why the last attempt to load more failed.
  final ApiException? moreError;

  /// Set when the items are an offline copy.
  final DateTime? storedAt;

  bool get hasMore => next != null;
}

/// Shared behaviour of every endless list: first page, further pages, refresh,
/// duplicate removal, and an optional offline copy of the first page.
abstract class PagedNotifier<T> extends AsyncNotifier<PagedState<T>> {
  Future<PageResult<T>> fetchPage(LemmyApi api, String? cursor);

  /// Identity, for dropping repeats: ranked feeds shift between pages.
  Object keyOf(T item);

  /// Return a key to store the first page for offline reading. [encode] and
  /// [decode] must then be overridden as well.
  String? get cacheKey => null;
  Json encode(T item) => throw UnimplementedError();
  T decodeItem(Json json) => throw UnimplementedError();

  /// Called with rows straight from the server.
  void onFresh(List<T> items) {}

  @override
  Future<PagedState<T>> build() async {
    final api = ref.watch(apiProvider);
    final key = cacheKey;
    if (key == null) {
      final page = await fetchPage(api, null);
      if (ref.mounted) onFresh(page.items);
      return PagedState(items: _unique(page.items), next: page.next);
    }
    final fetched = await fetchOrCached<PageResult<T>>(
      ref,
      key: key,
      fetch: () => fetchPage(api, null),
      encode: (page) => [for (final item in page.items) encode(item)],
      decode: (json) => PageResult(parseList(json, decodeItem)),
    );
    if (fetched.storedAt == null && ref.mounted) onFresh(fetched.value.items);
    return PagedState(
      items: _unique(fetched.value.items),
      next: fetched.value.next,
      storedAt: fetched.storedAt,
    );
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null ||
        !current.hasMore ||
        current.loadingMore ||
        state.isLoading) {
      return;
    }
    final pending = PagedState(
      items: current.items,
      next: current.next,
      loadingMore: true,
    );
    state = AsyncData(pending);
    PagedState<T> result;
    try {
      final page = await fetchPage(ref.read(apiProvider), current.next);
      result = PagedState(
        items: _unique([...current.items, ...page.items]),
        next: page.next,
      );
      if (!ref.mounted || !identical(state.value, pending)) return;
      onFresh(page.items);
    } on ApiException catch (e) {
      result = PagedState(
        items: current.items,
        next: current.next,
        moreError: e,
      );
    }
    // A refresh or account switch in the meantime makes this page obsolete.
    if (!ref.mounted || state.isLoading || !identical(state.value, pending)) {
      return;
    }
    state = AsyncData(result);
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    try {
      await future;
    } on ApiException {
      // Shown by the list itself.
    }
  }

  List<T> _unique(List<T> items) {
    final seen = <Object>{};
    return [
      for (final item in items)
        if (seen.add(keyOf(item))) item,
    ];
  }
}
