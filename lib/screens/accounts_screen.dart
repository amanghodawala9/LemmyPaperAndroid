import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../models/account.dart';
import '../providers/session_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_theme.dart';
import '../utils/navigation.dart';
import '../widgets/paper_card.dart';
import '../widgets/paper_image.dart';
import '../widgets/paper_scaffold.dart';
import '../widgets/ruled_line.dart';
import '../widgets/stamps.dart';

/// Switches between accounts and instances, and holds the few settings.
class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  Future<void> _remove(
    BuildContext context,
    WidgetRef ref,
    Account account,
  ) async {
    final verb = account.isLoggedIn ? 'Sign out' : 'Remove';
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$verb?'),
        content: Text(
          account.isLoggedIn
              ? 'This removes ${account.label} and its offline copies from '
                    'this device.'
              : 'This removes ${account.instance} from the list.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(verb, style: TextStyle(color: context.paper.stampRed)),
          ),
        ],
      ),
    );
    if (!(sure ?? false) || !context.mounted) return;
    final navigator = Navigator.of(context);
    final wasActive = ref.read(sessionProvider).activeId == account.id;
    await ref.read(sessionProvider.notifier).remove(account);
    if (wasActive) navigator.popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final mode = ref.watch(settingsProvider.select((s) => s.themeMode));
    return PaperScaffold(
      title: 'Accounts and settings',
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Accounts', style: context.type.titleLarge),
          const SizedBox(height: 10),
          PaperCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (i, account) in session.accounts.indexed) ...[
                  if (i > 0) const RuledLine(indent: 16),
                  ListTile(
                    selected: account.id == session.activeId,
                    selectedColor: context.paper.ink,
                    leading: Portrait(
                      name: account.username ?? account.instance,
                      url: account.avatar,
                    ),
                    title: Text(account.username ?? 'Guest'),
                    // A selected tile would tint this like the title.
                    subtitle: Text(
                      account.instance,
                      style: context.type.bodySmall,
                    ),
                    contentPadding: const EdgeInsets.only(left: 16, right: 4),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (account.id == session.activeId)
                          StampLabel('In use', color: context.paper.stampBlue),
                        IconButton(
                          tooltip: account.isLoggedIn ? 'Sign out' : 'Remove',
                          icon: const Icon(LucideIcons.logOut, size: 19),
                          onPressed: () => _remove(context, ref, account),
                        ),
                      ],
                    ),
                    onTap: account.id == session.activeId
                        ? null
                        : () async {
                            final navigator = Navigator.of(context);
                            await ref
                                .read(sessionProvider.notifier)
                                .switchTo(account.id);
                            navigator.popUntil((r) => r.isFirst);
                          },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          StampButton(
            label: 'Add account or instance',
            icon: LucideIcons.plus,
            filled: false,
            onPressed: () => openLogin(context),
          ),
          const SizedBox(height: 32),
          Text('Paper', style: context.type.titleLarge),
          const SizedBox(height: 10),
          PaperCard(
            padding: EdgeInsets.zero,
            child: RadioGroup<ThemeMode>(
              groupValue: mode,
              onChanged: (m) =>
                  ref.read(settingsProvider.notifier).update(themeMode: m),
              child: const Column(
                children: [
                  RadioListTile(
                    value: ThemeMode.light,
                    title: Text('Fresh'),
                    subtitle: Text('Cream paper, dark ink'),
                    secondary: _Swatch([PaperPalette.light]),
                  ),
                  RuledLine(indent: 16),
                  RadioListTile(
                    value: ThemeMode.dark,
                    title: Text('Aged'),
                    subtitle: Text('Dark brown paper, pale ink'),
                    secondary: _Swatch([PaperPalette.aged]),
                  ),
                  RuledLine(indent: 16),
                  RadioListTile(
                    value: ThemeMode.system,
                    title: Text('Match the device'),
                    subtitle: Text('Aged when the device is in dark mode'),
                    secondary: _Swatch([PaperPalette.light, PaperPalette.aged]),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          TextButton(
            onPressed: () => showLicensePage(
              context: context,
              applicationName: 'Lemmy Paper',
            ),
            child: const Text('Licences'),
          ),
        ],
      ),
    );
  }
}

/// A sample of each paper stock, printed with a letter in its own ink.
class _Swatch extends StatelessWidget {
  const _Swatch(this.stocks);
  final List<PaperPalette> stocks;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: 52,
      height: 40,
      foregroundDecoration: BoxDecoration(
        border: Border.all(color: context.paper.inkFaint, width: 0.8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final stock in stocks)
            Expanded(
              child: ColoredBox(
                color: stock.paper,
                child: Center(
                  child: Text(
                    'a',
                    textScaler: TextScaler.noScaling,
                    style: context.type.titleLarge!.copyWith(
                      color: stock.ink,
                      height: 1,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
