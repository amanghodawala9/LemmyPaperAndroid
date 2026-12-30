import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../models/comment.dart';
import '../models/person.dart';
import '../models/post.dart';
import '../providers/session_provider.dart';
import '../providers/user_providers.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../utils/navigation.dart';
import '../widgets/comment_tile.dart';
import '../widgets/notices.dart';
import '../widgets/paged_list_view.dart';
import '../widgets/figure_row.dart';
import '../widgets/paper_card.dart';
import '../widgets/paper_image.dart';
import '../widgets/paper_markdown.dart';
import '../widgets/paper_scaffold.dart';
import '../widgets/post_card.dart';
import '../widgets/ruled_line.dart';
import '../widgets/stamps.dart';
import 'accounts_screen.dart';

/// The Profile tab: the active account, or an invitation for guests.
class OwnProfileScreen extends ConsumerWidget {
  const OwnProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(apiProvider).account;
    if (account.username case final name?) {
      return ProfileScreen(handle: name, isTab: true);
    }
    return PaperScaffold(
      title: 'Profile',
      actions: const [_AccountsButton()],
      body: NoticeCard(
        icon: LucideIcons.user,
        title: 'Reading as a guest',
        message:
            'Sign in to vote, comment, save posts and subscribe on '
            '${account.instance}.',
        action: StampButton(
          label: 'Sign in',
          onPressed: () => openLogin(context, instance: account.instance),
        ),
      ),
    );
  }
}

class _AccountsButton extends StatelessWidget {
  const _AccountsButton();

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Accounts and settings',
    icon: const Icon(LucideIcons.settings),
    onPressed: () => pushScreen<void>(context, const AccountsScreen()),
  );
}

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key, required this.handle, this.isTab = false});

  /// "name" or "name@host".
  final String handle;
  final bool isTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(apiProvider).account;
    final person = ref.watch(personProvider(handle));
    // Saved items are private, so that tab exists on your own page only.
    final mine =
        account.isLoggedIn &&
        (handle == account.username || handle == account.label);
    final sections = [
      UserSection.posts,
      UserSection.comments,
      if (mine) UserSection.saved,
    ];
    return DefaultTabController(
      length: sections.length,
      child: PaperScaffold(
        title: person.value?.person.title ?? handle,
        actions: [if (isTab) const _AccountsButton()],
        bottom: TabBar(tabs: [for (final s in sections) Tab(text: s.label)]),
        body: person.hasError && !person.hasValue && !person.isLoading
            ? ErrorNotice(
                error: person.error!,
                onRetry: () => ref.invalidate(personProvider(handle)),
              )
            : TabBarView(
                children: [
                  for (final section in sections)
                    _Section(
                      query: (handle: handle, section: section),
                      person: person.value,
                    ),
                ],
              ),
      ),
    );
  }
}

class _Section extends ConsumerStatefulWidget {
  const _Section({required this.query, required this.person});
  final UserContentQuery query;
  final PersonView? person;

  @override
  ConsumerState<_Section> createState() => _SectionState();
}

class _SectionState extends ConsumerState<_Section>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final provider = userContentProvider(widget.query);
    final person = widget.person;
    return PagedListView<Object>(
      value: ref.watch(provider),
      onRefresh: () {
        ref.invalidate(personProvider(widget.query.handle));
        return ref.read(provider.notifier).refresh();
      },
      onLoadMore: () => ref.read(provider.notifier).loadMore(),
      header: person == null || widget.query.section == UserSection.saved
          ? null
          : _PersonHeader(person),
      emptyTitle: switch (widget.query.section) {
        UserSection.posts => 'No posts yet',
        UserSection.comments => 'No comments yet',
        UserSection.saved => 'Nothing saved yet',
      },
      emptyMessage: widget.query.section == UserSection.saved
          ? 'Tap the bookmark on a post or comment to keep it here.'
          : null,
      itemBuilder: (_, item, _) => switch (item) {
        PostView() => PostCard(view: item),
        CommentView() => CommentCard(view: item),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

class _PersonHeader extends StatelessWidget {
  const _PersonHeader(this.view);
  final PersonView view;

  @override
  Widget build(BuildContext context) {
    final person = view.person;
    final joined = person.published?.toLocal();
    return PaperCard(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Portrait(name: person.title, url: person.avatar, size: 72),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(person.title, style: context.type.headlineSmall),
                    if (person.handle != person.title) ...[
                      const SizedBox(height: 2),
                      Text(person.handle, style: context.type.bodySmall),
                    ],
                  ],
                ),
              ),
              if (person.botAccount) const StampLabel('Bot'),
            ],
          ),
          if (person.bio?.trim().isNotEmpty ?? false) ...[
            const SizedBox(height: 14),
            PaperMarkdown(person.bio!, small: true),
          ],
          const SizedBox(height: 14),
          const RuledLine(),
          const SizedBox(height: 12),
          FigureRow([
            (compactNumber(view.postCount), 'posts'),
            (compactNumber(view.commentCount), 'comments'),
            if (joined != null) ('${joined.year}', 'joined'),
          ]),
        ],
      ),
    );
  }
}
