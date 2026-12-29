import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/account.dart';
import '../models/json.dart';

/// Saves accounts, tokens included, in the app's private preferences.
class AccountStore {
  const AccountStore(this._prefs);
  final SharedPreferences _prefs;

  static const _accountsKey = 'accounts';
  static const _activeKey = 'active_account';

  List<Account> readAccounts() {
    final raw = _prefs.getString(_accountsKey);
    if (raw == null) return const [];
    try {
      return parseList(jsonDecode(raw), Account.fromJson);
    } catch (_) {
      return const []; // Unreadable data: start at the login screen.
    }
  }

  String? readActiveId() => _prefs.getString(_activeKey);

  Future<void> write(List<Account> accounts, String? activeId) async {
    await _prefs.setString(
      _accountsKey,
      jsonEncode([for (final a in accounts) a.toJson()]),
    );
    if (activeId == null) {
      await _prefs.remove(_activeKey);
    } else {
      await _prefs.setString(_activeKey, activeId);
    }
  }
}
