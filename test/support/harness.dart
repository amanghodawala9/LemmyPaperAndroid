import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:lemmy_paper/app.dart';
import 'package:lemmy_paper/models/account.dart';
import 'package:lemmy_paper/providers/core_providers.dart';
import 'package:lemmy_paper/services/cache_service.dart';
import 'package:lemmy_paper/theme/app_theme.dart';
import 'package:lemmy_paper/widgets/paper_texture.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_server.dart';
import 'fixtures.dart' as fx;

const ada = Account(instance: fx.host, username: 'ada', jwt: 'secret');
const guest = Account(instance: fx.host);

/// Cache kept in memory: real file IO never completes under fake async.
class MemoryCache extends CacheService {
  MemoryCache() : super(null);
  final entries = <String, CacheEntry>{};

  @override
  Future<CacheEntry?> read(String account, String key) async =>
      entries['$account|$key'];

  @override
  Future<void> write(String account, String key, Object? value) async =>
      entries['$account|$key'] = CacheEntry(
        jsonDecode(jsonEncode(value)),
        DateTime.now(),
      );

  @override
  Future<void> clearAccount(String account) async =>
      entries.removeWhere((k, _) => k.startsWith('$account|'));
}

Future<LazyBox<String>> openTempBox(Directory dir) {
  Hive.init(dir.path);
  return Hive.openLazyBox<String>('cache');
}

/// Pumps the whole app on a phone-sized screen.
Future<SharedPreferences> pumpApp(
  WidgetTester tester,
  FakeServer server, {
  List<Account> accounts = const [ada],
  MemoryCache? cache,
  Map<String, Object> prefs = const {},
  Size? size,
}) async {
  tester.view
    ..physicalSize = size == null ? const Size(1080, 2280) : size * 2.625
    ..devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  GoogleFonts.config.allowRuntimeFetching = false;
  SharedPreferences.setMockInitialValues({
    if (accounts.isNotEmpty) ...{
      'accounts': jsonEncode([for (final a in accounts) a.toJson()]),
      'active_account': accounts.first.id,
    },
    ...prefs,
  });
  final store = await SharedPreferences.getInstance();
  // Fonts load on first use, and a late one would outlive the test.
  AppTheme.light;
  AppTheme.stamp(Colors.black);
  await tester.runAsync(GoogleFonts.pendingFonts);
  await tester.runAsync(PaperTexture.warmUp);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        sharedPreferencesProvider.overrideWithValue(store),
        cacheProvider.overrideWithValue(cache ?? MemoryCache()),
        dioFactoryProvider.overrideWithValue(server.dio),
      ],
      child: const LemmyPaperApp(),
    ),
  );
  await tester.pumpAndSettle();
  return store;
}
