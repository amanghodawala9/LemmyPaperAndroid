import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/account_store.dart';
import '../services/cache_service.dart';

/// Opened in main() and supplied through overrides, so everything downstream
/// can read them synchronously.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Override in main()'),
);
final cacheProvider = Provider<CacheService>(
  (ref) => throw UnimplementedError('Override in main()'),
);

/// Tests replace this with a Dio that has a fake adapter.
final dioFactoryProvider = Provider<Dio Function()>((ref) => Dio.new);

final accountStoreProvider = Provider<AccountStore>(
  (ref) => AccountStore(ref.watch(sharedPreferencesProvider)),
);
