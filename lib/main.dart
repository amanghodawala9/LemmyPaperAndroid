import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'providers/core_providers.dart';
import 'services/cache_service.dart';
import 'widgets/paper_texture.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Every font the theme uses is bundled, so never ask Google for one.
  GoogleFonts.config.allowRuntimeFetching = false;
  LicenseRegistry.addLicense(() async* {
    for (final (font, file) in [
      ('Crimson Pro', 'CrimsonPro-OFL'),
      ('Libre Baskerville', 'LibreBaskerville-OFL'),
      ('Special Elite', 'SpecialElite-LICENSE'),
    ]) {
      final text = await rootBundle.loadString('assets/google_fonts/$file.txt');
      yield LicenseEntryWithLineBreaks([font], text);
    }
  });

  final (prefs, cache, _) = await (
    SharedPreferences.getInstance(),
    CacheService.open(),
    PaperTexture.warmUp(),
  ).wait;

  runApp(
    ProviderScope(
      // Riverpod retries failed providers by default. Here the reader decides,
      // with a visible error and a button.
      retry: (_, _) => null,
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        cacheProvider.overrideWithValue(cache),
      ],
      child: const LemmyPaperApp(),
    ),
  );
}
