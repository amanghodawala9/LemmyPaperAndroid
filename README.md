# Lemmy Paper

An Android client for [Lemmy](https://join-lemmy.org) that looks and feels like
a printed paper: cream stock with visible grain, torn-edge clippings, bookish
type, and votes that land as ink stamps.

## Run it

You need the Flutter SDK (stable, 3.50 or newer), JDK 21 and the Android SDK.
`flutter doctor` tells you what is missing.

```sh
flutter pub get
flutter run                  # on a connected device or emulator
flutter test                 # no network needed
flutter build apk --release  # build/app/outputs/flutter-apk/app-release.apk
```

Every push to `main` publishes a signed APK under **Releases** on GitHub, and
each one installs over the last. Versions up to v1.0.3 used throwaway debug
keys, so uninstall those once before moving to a newer release.

The certificate's SHA-256 fingerprint, for checking a download with
`apksigner verify --print-certs`:

```
2fc75186edf1517c16e92fbd0d316b5e251f1b39ad0800404cd106773fc9a2bc
```

Your own release builds use the debug key unless `android/key.properties`
(ignored by git) names a keystore:

```properties
storeFile=/path/to/release.jks
storePassword=...
keyAlias=...
```

On first launch, enter an instance (default `lemmy.world`) and sign in, or
choose **Read as a guest**. Add more accounts and instances, and change the
paper, under **Profile → settings icon**.

## What it does

- Sign-in with two-factor support, several accounts, guest access to any instance
- Subscribed, Local and All feeds, sorted by Hot, Active, New or Top, with endless scroll
- Nested comments that fold, with missing branches loaded on demand
- Voting, saving, commenting, replying and subscribing
- New posts with text, a link or an uploaded picture, and a Markdown preview
- Search across posts, communities and people
- Profiles with posts, comments and your saved items
- An offline copy of the feeds, posts, comments and profiles you last opened

## Layout

```
lib/
  main.dart, app.dart   startup and root widget
  models/               data classes with fromJson/toJson, comment tree
  services/             API client, one service per area, account store, cache
  providers/            Riverpod state
  screens/              one file per screen
  widgets/              PaperScaffold, PaperCard, PaperTexture, stamps, lists
  theme/                palette, AppTheme, page-turn transition
  utils/                formatting, navigation, instance address parsing
test/                   unit tests, and app tests against a fake server
```

Data flows one way: screen → provider → service → `LemmyClient` (Dio).

- **Switching accounts.** `apiProvider` is bound to the active account. Every
  data provider watches it, so a switch reloads everything.
- **Votes, saves and subscriptions** go through `OverlayNotifier`. It shows the
  change at once, rolls back if the server refuses, and keeps every screen that
  shows the same item in step.
- **Endless lists** extend `PagedNotifier` and render with `PagedListView`.
- **Look.** Colours live in `theme/paper_palette.dart`, everything else in
  `theme/app_theme.dart`. `test/design_test.dart` checks text contrast in both
  themes and that screens fit small phones, large text and landscape.

## Good to know

- Needs Lemmy 0.19 or newer, which is where bearer tokens and cursor paging
  arrived in `/api/v3`. Older servers are refused at sign-in.
- Tokens are kept in the app's private `shared_preferences`, unencrypted, and
  Android backup is switched off so they stay on the device. To encrypt them,
  swap the storage inside `services/account_store.dart`.
- Lemmy sends at most 300 comments per request. Missing replies can be loaded
  in place, but top-level comments beyond that limit are not reachable.
- Not included yet: inbox and private messages, editing and deleting,
  reporting, and moderation tools.

The [ui-ux-pro-max](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill)
design skill for Claude Code (MIT) is in `.claude/skills`. The app does not use it.

Fonts are bundled in `assets/google_fonts` with their licences.
