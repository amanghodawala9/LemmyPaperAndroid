import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/session_provider.dart';
import '../services/api_exception.dart';
import 'navigation.dart';

/// Runs something that needs an account. Guests get a prompt to sign in
/// instead, and failures are shown as a note. Returns whether it succeeded.
Future<bool> runAsUser(
  BuildContext context,
  WidgetRef ref,
  String what,
  Future<void> Function() action,
) async {
  if (!checkLoggedIn(context, ref, what)) return false;
  return runWithNote(context, ref, action);
}

/// Returns true when signed in; otherwise explains why [what] needs it.
bool checkLoggedIn(BuildContext context, WidgetRef ref, String what) {
  if (ref.read(isLoggedInProvider)) return true;
  final instance = ref.read(apiProvider).account.instance;
  showNote(
    context,
    'Sign in to $what.',
    action: SnackBarAction(
      label: 'Sign in',
      onPressed: () => openLogin(context, instance: instance),
    ),
  );
  return false;
}

Future<bool> runWithNote(
  BuildContext context,
  WidgetRef ref,
  Future<void> Function() action,
) async {
  final account = ref.read(apiProvider).account;
  try {
    await action();
    return true;
  } on ApiException catch (e) {
    if (context.mounted) {
      showNote(
        context,
        e.message,
        action: e.kind == ApiErrorKind.unauthorized
            ? SnackBarAction(
                label: 'Sign in',
                onPressed: () => openLogin(
                  context,
                  instance: account.instance,
                  username: account.username,
                ),
              )
            : null,
      );
    }
    return false;
  }
}
