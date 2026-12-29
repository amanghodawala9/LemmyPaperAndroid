import 'dart:convert';

import 'package:hive_ce_flutter/hive_ce_flutter.dart';

class CacheEntry {
  const CacheEntry(this.value, this.storedAt);
  final Object? value;
  final DateTime storedAt;
}

/// Last good copy of what the reader opened, for reading offline.
///
/// Keys start with the account id, so accounts never see each other's data and
/// signing out can erase exactly one of them. Without a [_box] (storage failed
/// to open) every read misses and the app simply works online only.
class CacheService {
  CacheService(this._box);

  final LazyBox<String>? _box;

  static const _maxEntries = 150;

  static Future<CacheService> open() async {
    try {
      await Hive.initFlutter();
      final cache = CacheService(await Hive.openLazyBox<String>('cache'));
      await cache.prune();
      return cache;
    } catch (_) {
      return CacheService(null);
    }
  }

  static String _key(String account, String key) => '$account|$key';

  Future<CacheEntry?> read(String account, String key) async {
    try {
      final raw = await _box?.get(_key(account, key));
      if (raw == null) return null;
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return CacheEntry(
        json['v'],
        DateTime.fromMillisecondsSinceEpoch(json['t'] as int),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> write(String account, String key, Object? value) async {
    try {
      final box = _box;
      if (box == null) return;
      await box.put(
        _key(account, key),
        jsonEncode({'t': DateTime.now().millisecondsSinceEpoch, 'v': value}),
      );
    } catch (_) {
      // Losing a cache write is harmless.
    }
  }

  Future<void> clearAccount(String account) async {
    final box = _box;
    if (box == null) return;
    await box.deleteAll(
      box.keys.where((k) => (k as String).startsWith('$account|')).toList(),
    );
    await box.compact();
  }

  /// Drops the oldest entries beyond [_maxEntries].
  Future<void> prune() async {
    final box = _box;
    if (box == null || box.length <= _maxEntries) return;
    final stamped = <(String, int)>[];
    for (final key in box.keys.cast<String>().toList()) {
      final raw = await box.get(key);
      // The timestamp comes first, so this avoids decoding whole entries.
      final match = RegExp(r'^\{"t":(\d+)').firstMatch(raw ?? '');
      stamped.add((key, match == null ? 0 : int.parse(match[1]!)));
    }
    stamped.sort((a, b) => a.$2.compareTo(b.$2));
    await box.deleteAll(
      stamped.take(stamped.length - _maxEntries).map((e) => e.$1),
    );
  }
}
