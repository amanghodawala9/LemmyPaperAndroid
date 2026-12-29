import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/account.dart';
import '../services/api_exception.dart';
import '../services/lemmy_api.dart';
import '../services/lemmy_client.dart';
import '../utils/instance_host.dart';
import 'core_providers.dart';

class SessionState {
  const SessionState({this.accounts = const [], this.activeId});

  final List<Account> accounts;
  final String? activeId;

  Account? get active {
    for (final a in accounts) {
      if (a.id == activeId) return a;
    }
    return null;
  }
}

/// Signed-in accounts, guest instances, and which one is in use.
class SessionNotifier extends Notifier<SessionState> {
  @override
  SessionState build() {
    final store = ref.watch(accountStoreProvider);
    final accounts = store.readAccounts();
    final saved = SessionState(
      accounts: accounts,
      activeId: store.readActiveId(),
    );
    if (saved.active != null || accounts.isEmpty) return saved;
    return SessionState(accounts: accounts, activeId: accounts.first.id);
  }

  LemmyApi _apiFor(Account account) => LemmyApi(
    account,
    LemmyClient(
      instance: account.instance,
      jwt: account.jwt,
      dio: ref.read(dioFactoryProvider)(),
    ),
  );

  /// Signs in and makes the account active. An existing entry for the same
  /// user is replaced, which is also how an expired session is renewed.
  Future<void> login({
    required String instance,
    required String username,
    required String password,
    String? totp,
  }) async {
    final host = parseInstanceHost(instance);
    final guest = _apiFor(Account(instance: host));
    await _requireSupported(guest);
    final jwt = await guest.auth.login(
      usernameOrEmail: username,
      password: password,
      totp: totp,
    );
    // The login field may hold an email, so ask the server for the username.
    final site = await _apiFor(Account(instance: host, jwt: jwt)).auth.site();
    final me = site.me;
    if (me == null) throw ApiException.malformed;
    await _activate(
      Account(instance: host, username: me.name, jwt: jwt, avatar: me.avatar),
    );
  }

  /// Reads [instance] without signing in.
  Future<void> browseAsGuest(String instance) async {
    final account = Account(instance: parseInstanceHost(instance));
    await _requireSupported(_apiFor(account));
    await _activate(account);
  }

  Future<void> switchTo(String accountId) =>
      _set(SessionState(accounts: state.accounts, activeId: accountId));

  /// Forgets an account and its cached reading, and revokes its token.
  Future<void> remove(Account account) async {
    final rest = [
      for (final a in state.accounts)
        if (a.id != account.id) a,
    ];
    final activeId = state.activeId == account.id
        ? (rest.isEmpty ? null : rest.first.id)
        : state.activeId;
    final api = _apiFor(account);
    final cache = ref.read(cacheProvider);
    await _set(SessionState(accounts: rest, activeId: activeId));
    await cache.clearAccount(account.id);
    if (account.isLoggedIn) {
      // Best effort: signing out must also work offline.
      unawaited(api.auth.logout().catchError((_) {}));
    }
  }

  Future<void> _requireSupported(LemmyApi api) async {
    final site = await api.auth.site();
    if (site.isSupported) return;
    throw ApiException(
      ApiErrorKind.rejected,
      '${api.account.instance} runs Lemmy ${site.version}. '
      'This app needs 0.19 or newer.',
    );
  }

  Future<void> _activate(Account account) => _set(
    SessionState(
      accounts: [
        for (final a in state.accounts)
          if (a.id != account.id) a,
        account,
      ],
      activeId: account.id,
    ),
  );

  Future<void> _set(SessionState next) async {
    state = next;
    await ref.read(accountStoreProvider).write(next.accounts, next.activeId);
  }
}

final sessionProvider = NotifierProvider<SessionNotifier, SessionState>(
  SessionNotifier.new,
);

/// The API for the active account. Everything that loads data watches this, so
/// switching accounts reloads the whole app.
final apiProvider = Provider<LemmyApi>((ref) {
  final account =
      ref.watch(sessionProvider.select((s) => s.active)) ??
      const Account(instance: defaultInstance);
  final client = LemmyClient(
    instance: account.instance,
    jwt: account.jwt,
    dio: ref.watch(dioFactoryProvider)(),
  );
  ref.onDispose(client.close);
  return LemmyApi(account, client);
});

final isLoggedInProvider = Provider<bool>(
  (ref) => ref.watch(apiProvider).account.isLoggedIn,
);
