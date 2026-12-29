import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/enums.dart';
import 'core_providers.dart';

class Settings {
  const Settings({
    this.themeMode = ThemeMode.light,
    this.sort = PostSort.active,
    this.listing = ListingType.all,
  });

  final ThemeMode themeMode;

  /// Last choices on the front page, restored at the next launch.
  final PostSort sort;
  final ListingType listing;
}

class SettingsNotifier extends Notifier<Settings> {
  static const _theme = 'theme_mode';
  static const _sort = 'feed_sort';
  static const _listing = 'feed_listing';

  @override
  Settings build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    const fallback = Settings();
    T read<T extends Enum>(String key, List<T> values, T or) =>
        values.asNameMap()[prefs.getString(key)] ?? or;
    return Settings(
      themeMode: read(_theme, ThemeMode.values, fallback.themeMode),
      sort: read(_sort, PostSort.values, fallback.sort),
      listing: read(_listing, ListingType.values, fallback.listing),
    );
  }

  void update({ThemeMode? themeMode, PostSort? sort, ListingType? listing}) {
    state = Settings(
      themeMode: themeMode ?? state.themeMode,
      sort: sort ?? state.sort,
      listing: listing ?? state.listing,
    );
    ref.read(sharedPreferencesProvider)
      ..setString(_theme, state.themeMode.name)
      ..setString(_sort, state.sort.name)
      ..setString(_listing, state.listing.name);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, Settings>(
  SettingsNotifier.new,
);
