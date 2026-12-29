import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/session_provider.dart';
import '../services/api_exception.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../utils/navigation.dart';
import 'stamps.dart';

/// Loading: a pen line drawn back and forth.
class InkLoader extends StatelessWidget {
  const InkLoader({super.key, this.label = 'Loading'});
  final String label;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: SizedBox(
        width: 96,
        child: LinearProgressIndicator(
          semanticsLabel: label,
          minHeight: 2,
          color: context.paper.inkSoft,
          backgroundColor: context.paper.rule,
        ),
      ),
    ),
  );
}

/// Centred message for empty and failed states.
class NoticeCard extends StatelessWidget {
  const NoticeCard({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 34, color: context.paper.inkFaint),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: context.type.titleLarge,
          ),
          if (message != null) ...[
            const SizedBox(height: 8),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: context.type.bodyMedium!.copyWith(
                color: context.paper.inkSoft,
              ),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 20), action!],
        ],
      ),
    ),
  );
}

/// What went wrong, and the way forward: retry, or sign in again.
class ErrorNotice extends ConsumerWidget {
  const ErrorNotice({super.key, required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final e = error;
    final kind = e is ApiException ? e.kind : null;
    final account = ref.watch(apiProvider).account;
    final signIn = kind == ApiErrorKind.unauthorized;
    return NoticeCard(
      icon: switch (kind) {
        ApiErrorKind.unreachable => LucideIcons.cloudOff,
        ApiErrorKind.unauthorized => LucideIcons.lock,
        _ => LucideIcons.triangleAlert,
      },
      title: switch (kind) {
        ApiErrorKind.unreachable => 'No delivery',
        ApiErrorKind.unauthorized => 'Signed out',
        ApiErrorKind.notFound => 'Not found',
        _ => 'That did not work',
      },
      message: e is ApiException ? e.message : 'Something unexpected happened.',
      action: signIn
          ? StampButton(
              label: 'Sign in',
              onPressed: () => openLogin(
                context,
                instance: account.instance,
                username: account.username,
              ),
            )
          : StampButton(
              label: 'Try again',
              icon: LucideIcons.rotateCcw,
              filled: false,
              onPressed: onRetry,
            ),
    );
  }
}

/// Shown above anything served from the offline copy.
class StaleBanner extends StatelessWidget {
  const StaleBanner({super.key, required this.storedAt});
  final DateTime storedAt;

  @override
  Widget build(BuildContext context) {
    final paper = context.paper;
    final ago = timeAgo(storedAt);
    return Container(
      color: paper.sunken,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      child: Row(
        children: [
          Icon(LucideIcons.cloudOff, size: 16, color: paper.inkSoft),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Offline. This copy was saved ${ago == 'now' ? 'just now' : 'at an earlier visit ($ago)'}.',
              style: context.type.bodySmall!.copyWith(color: paper.inkSoft),
            ),
          ),
        ],
      ),
    );
  }
}
