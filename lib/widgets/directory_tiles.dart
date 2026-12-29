import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/community.dart';
import '../models/enums.dart';
import '../models/person.dart';
import '../providers/overlay_provider.dart';
import '../theme/app_theme.dart';
import '../utils/actions.dart';
import '../utils/format.dart';
import '../utils/navigation.dart';
import 'paper_image.dart';
import 'stamps.dart';

/// Directory entries sit on ruled lines rather than on cards.
class _Entry extends StatelessWidget {
  const _Entry({
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.image,
    this.trailing,
  });

  final String title;
  final String subtitle;
  final String? image;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        child: Row(
          children: [
            Portrait(name: title, url: image, size: 42),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.type.titleMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle, style: context.type.bodySmall),
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 10), trailing!],
          ],
        ),
      ),
    ),
  );
}

class CommunityTile extends ConsumerWidget {
  const CommunityTile({super.key, required this.view, this.onPick});

  final CommunityView view;

  /// Turns the tile into a choice: replaces the default tap and hides the
  /// subscribe button.
  final VoidCallback? onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = view.community;
    return _Entry(
      title: c.title,
      image: c.icon,
      subtitle: '${c.handle} · ${plural(view.subscribers, 'subscriber')}',
      onTap: onPick ?? () => openCommunity(context, c.handle),
      trailing: onPick == null ? SubscribeButton(view: view) : null,
    );
  }
}

class PersonTile extends StatelessWidget {
  const PersonTile({super.key, required this.view});
  final PersonView view;

  @override
  Widget build(BuildContext context) => _Entry(
    title: view.person.title,
    image: view.person.avatar,
    subtitle:
        '${view.person.handle} · ${plural(view.postCount, 'post')}, '
        '${plural(view.commentCount, 'comment')}',
    onTap: () => openProfile(context, view.person.handle),
  );
}

class SubscribeButton extends ConsumerWidget {
  const SubscribeButton({super.key, required this.view});
  final CommunityView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = this.view.community.id;
    final view =
        ref.watch(communityOverlayProvider.select((m) => m[id])) ?? this.view;
    return StampButton(
      dense: true,
      filled: !view.isFollowing,
      label: switch (view.subscribed) {
        SubscribedState.subscribed => 'Subscribed',
        SubscribedState.pending => 'Pending',
        SubscribedState.notSubscribed => 'Subscribe',
      },
      onPressed: () => runAsUser(
        context,
        ref,
        'subscribe',
        () => ref.read(communityOverlayProvider.notifier).toggleFollow(view),
      ),
    );
  }
}
