import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'providers/session_provider.dart';
import 'providers/settings_provider.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'theme/app_theme.dart';

class LemmyPaperApp extends ConsumerWidget {
  const LemmyPaperApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(sessionProvider.select((s) => s.active));
    return MaterialApp(
      title: 'Lemmy Paper',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.aged,
      themeMode: ref.watch(settingsProvider.select((s) => s.themeMode)),
      home: account == null
          ? const LoginScreen(isRoot: true)
          // A new key per account: tabs and scroll positions start afresh.
          : HomeShell(key: ValueKey(account.id)),
    );
  }
}
