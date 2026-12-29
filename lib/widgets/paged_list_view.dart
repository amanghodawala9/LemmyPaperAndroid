import 'package:flutter_riverpod/flutter_riverpod.dart'
    show AsyncValue, AsyncValueExtensions;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/paged_notifier.dart';
import '../theme/app_theme.dart';
import '../utils/navigation.dart';
import 'notices.dart';
import 'skeletons.dart';
import 'stamps.dart';

/// Endless list over a [PagedNotifier]: first load, empty, error, pull to
/// refresh, offline notice and "load more" at the end.
class PagedListView<T> extends StatefulWidget {
  const PagedListView({
    super.key,
    required this.value,
    required this.onRefresh,
    required this.onLoadMore,
    required this.itemBuilder,
    required this.emptyTitle,
    this.emptyMessage,
    this.header,
    this.pinned,
    this.stories = true,
    this.padding = const EdgeInsets.fromLTRB(16, 16, 16, 104),
    this.separator = const SizedBox(height: 16),
  });

  final AsyncValue<PagedState<T>> value;
  final Future<void> Function() onRefresh;
  final VoidCallback onLoadMore;
  final Widget Function(BuildContext context, T item, int index) itemBuilder;
  final String emptyTitle;
  final String? emptyMessage;

  /// Scrolls with the list and stays visible in every state.
  final Widget? header;

  /// Follows the header and stays at the top while the list scrolls.
  final Widget? pinned;

  /// Whether rows are cards or directory lines. Picks the loading skeleton.
  final bool stories;
  final EdgeInsets padding;
  final Widget separator;

  @override
  State<PagedListView<T>> createState() => _PagedListViewState<T>();
}

class _PagedListViewState<T> extends State<PagedListView<T>> {
  @override
  void didUpdateWidget(PagedListView<T> old) {
    super.didUpdateWidget(old);
    // A failed refresh keeps the old rows on screen, so say that it failed.
    final value = widget.value;
    if (old.value.isLoading &&
        !value.isLoading &&
        value.hasError &&
        value.hasValue) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showNote(context, 'Could not refresh. ${value.error}');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final PagedListView(:value, :onRefresh, :onLoadMore, :header) = widget;
    // isReloading means the account changed: the old rows belong to another
    // instance and must not stay on screen.
    final page = value.isReloading ? null : value.value;

    final Widget body;
    if (page == null) {
      body = value.hasError && !value.isLoading
          ? SliverFillRemaining(
              hasScrollBody: false,
              child: ErrorNotice(error: value.error!, onRetry: onRefresh),
            )
          : SliverPadding(
              padding: widget.padding,
              sliver: SliverToBoxAdapter(
                child: widget.stories
                    ? const StorySkeletons()
                    : const RowSkeletons(),
              ),
            );
    } else if (page.items.isEmpty) {
      body = SliverFillRemaining(
        hasScrollBody: false,
        child: NoticeCard(
          icon: LucideIcons.feather,
          title: widget.emptyTitle,
          message: widget.emptyMessage,
        ),
      );
    } else {
      body = SliverPadding(
        padding: widget.padding,
        sliver: SliverList.separated(
          itemCount: page.items.length + 1,
          separatorBuilder: (_, _) => widget.separator,
          itemBuilder: (context, i) => i < page.items.length
              ? widget.itemBuilder(context, page.items[i], i)
              : _Footer(page: page, onLoadMore: onLoadMore),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      color: context.paper.sepia,
      backgroundColor: context.paper.raised,
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          // Start early enough that a steady reader never sees the end. After
          // a failure, wait for the button instead of hammering the server.
          if (n.metrics.axis == Axis.vertical &&
              n.metrics.extentAfter < 900 &&
              page != null &&
              page.moreError == null) {
            onLoadMore();
          }
          return false;
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            if (header != null) SliverToBoxAdapter(child: header),
            if (widget.pinned != null) PinnedHeaderSliver(child: widget.pinned),
            if (page?.storedAt case final storedAt?)
              SliverToBoxAdapter(child: StaleBanner(storedAt: storedAt)),
            body,
          ],
        ),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.page, required this.onLoadMore});

  final PagedState<Object?> page;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    if (page.moreError case final error?) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          children: [
            Text(
              error.message,
              textAlign: TextAlign.center,
              style: context.type.bodySmall,
            ),
            const SizedBox(height: 10),
            StampButton(
              label: 'Try again',
              filled: false,
              dense: true,
              onPressed: onLoadMore,
            ),
          ],
        ),
      );
    }
    if (page.loadingMore) return const InkLoader(label: 'Loading more');
    if (page.hasMore) {
      // Lists shorter than the screen never scroll, so offer a button too.
      return Center(
        child: TextButton(
          onPressed: onLoadMore,
          child: const Text('Load more'),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Text(
        'The end',
        textAlign: TextAlign.center,
        style: context.type.bodySmall!.copyWith(fontStyle: FontStyle.italic),
      ),
    );
  }
}
