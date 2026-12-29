import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/api_exception.dart';
import 'core_providers.dart';
import 'session_provider.dart';

/// A value, and when it was stored if it had to come from the cache.
class Fetched<T> {
  const Fetched(this.value, {this.storedAt});
  final T value;
  final DateTime? storedAt;
}

/// Network first. Falls back to the last stored copy only when the server
/// cannot be reached; a refusal is a real answer and is passed on.
Future<Fetched<T>> fetchOrCached<T>(
  Ref ref, {
  required String key,
  required Future<T> Function() fetch,
  required Object? Function(T) encode,
  required T Function(Object?) decode,
}) async {
  final cache = ref.read(cacheProvider);
  final account = ref.read(apiProvider).account.id;
  try {
    final value = await fetch();
    await cache.write(account, key, encode(value));
    return Fetched(value);
  } on ApiException catch (e) {
    if (e.kind != ApiErrorKind.unreachable) rethrow;
    final entry = await cache.read(account, key);
    if (entry == null) rethrow;
    final T value;
    try {
      value = decode(entry.value);
    } catch (_) {
      throw e; // Stored by an older version in another shape.
    }
    return Fetched(value, storedAt: entry.storedAt);
  }
}
