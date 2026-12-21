# PodFlow

English | [Deutsch](README.de.md)

> [!NOTE]
> **PodFlow is vibecoded:** It has been developed, tested, and shaped through an iterative dialogue with AI assistance, including GitHub Copilot. The project is growing step by step; the roadmap shows what is complete and what is still ahead.

A calm, privacy-focused podcast player. Feeds and playback state stay on your device; fetching feeds, searching, and streaming require an internet connection.

## License

PodFlow is licensed under the [Apache License 2.0](LICENSE).

## What the app can do today

- **Manage feeds:** Add, subscribe to, refresh, favourite, and remove podcasts using RSS or Atom URLs. Podcast details provide subscribe and unsubscribe controls, and episode details link back to their podcast.
- **Discover podcasts:** Search Apple iTunes and subscribe to search results.
- **Organise episodes:** Browse new, saved, in-progress, and downloaded episodes. Mark in-progress episodes as played, and play a whole home section as a queue in the selected sort order.
- **Local storage:** Feeds, episodes, settings, favourites, playback progress, and downloads are stored locally. Feed refreshes preserve user state (`is_favorite`, progress, `is_completed`, and bucket) as well as existing download paths.
- **Web app:** The responsive browser version runs on the device and keeps its database in IndexedDB and preferences in browser storage. It streams audio but does not support offline audio downloads. RSS feeds must allow browser CORS requests.
- **First run and data controls:** A guided onboarding appears for an empty library. An advanced settings section can remove all local user data.
- **Updates and sharing:** PodFlow can check GitHub for updates and share podcasts or episodes by link, with downloaded episode audio supported on native platforms.
- **Play audio:** Stream episodes or play downloads, pause and resume, move through a queue, skip, and adjust playback speed. Progress is saved, and a sleep timer is available.
- **Listen offline:** Download individual episodes and remove downloads later.
- **Background playback:** Android and iOS are configured for media notifications and background controls.
- **Linux audio:** Linux desktop playback uses `just_audio_media_kit` and the bundled Media Kit libraries.
- **Personalise the app:** Set the accent colour, language (German, Saxon (`Säggssch`), English (UK), French), formality (informal or formal address), region, sort order, and default or podcast-specific episode limits. Configure or disable the Surprise List by topic, additional podcast languages, and number of podcasts (1–50, default 3).
- **Cross-platform foundation:** Flutter desktop builds for Windows, Linux, and macOS, plus platform-specific integrations for Android, iOS, and iPadOS.

When refreshed, the Surprise List finds random podcasts matching the selected topics in the primary and additional languages, showing each podcast's latest episode. These discovered podcasts do not appear as regular subscriptions. Cloud sync, backup and export, and third-party account integrations are also not implemented.

## Technology

- **Framework:** Flutter
- **Database:** SQLite via `sqflite_common_ffi` on desktop and WebAssembly/IndexedDB on web
- **Feed import:** `rss_dart` and `http` for RSS and Atom
- **Audio:** `just_audio`, `just_audio_windows`, `just_audio_media_kit`, `media_kit_libs_linux`, `just_audio_background`, and `audio_session`
- **Local files and settings:** `path_provider` on native platforms and browser storage on web

## Release builds

The [v1.1.0 GitHub release](https://github.com/R-Win-94/podflow/releases/tag/v1.1.0) includes Windows x64/ARM64 installers, Linux x86_64/ARM64 AppImage and Flatpak packages, and signed Android APK/App Bundle artifacts when the repository signing secrets are configured. The GitHub Pages workflow builds the web app from `main` at [R-Win-94.github.io/podflow](https://r-win-94.github.io/podflow/). Native Apple builds are not planned upstream; a community fork with Apple Developer signing access can add them. See [docs/release.md](docs/release.md) for details.

## Getting started

You need the Flutter SDK version specified in `pubspec.yaml`. Windows desktop builds also require Visual Studio Build Tools.

```bash
flutter pub get
flutter run -d windows
```

To run the web version locally, set up its SQLite WebAssembly assets once, then use a Chromium-based browser such as Edge or Vivaldi:

```bash
dart run sqflite_common_ffi_web:setup
flutter run -d web-server
```

Open the localhost URL printed by Flutter in Edge or Vivaldi; this does not require Google Chrome to be installed.

The database is scoped to the browser origin. Clearing that origin's site data removes PodFlow's local data. Browser feed access may fail when a podcast host does not enable CORS.

## Roadmap

### Release 1 – Released

- [x] Complete localization and onboarding.
- [x] Publish the first desktop and web releases.

### Release 2 – Released

- [x] Add backup, export, import, sharing, and update discovery.
- [x] Publish Windows and Linux packages for the 1.0.x release line.

### Release 3 – Export and update fixes – Released

- [x] Offer both **Share** and **Save As** when exporting user data.
- [x] Check for updates at application startup.
- [x] Fix Windows automatic download and installation so it does not open the browser when automatic installation is enabled.
- [x] Hide the automatic download and installation option when the current platform does not support standalone in-app updates.

### Release 4 – Android and chart data – Released

- [x] Android support, including signed APK/App Bundle builds from the shared project keystore.
- [x] Add live national Top-100 podcast charts for the country selected in onboarding and settings.
- [x] Add international Top-100 podcast charts across the languages selected in onboarding and settings.
- [x] Replace free-text regions with a searchable country list and add the most important podcast languages.

### Release 5 – Account and YouTube integration

- Optional third-party account storage, starting with Google.
- Import YouTube channels and episodes, with or without YouTube sign-in.
- Let signed-in users select subscribed channels to hear as podcasts, without a video player.

### Release 6 – Information and discovery

- Add an in-app About page with repository links, contributors, and PodFlow/open-source licenses.
- Add a Help button in the main menu linking to a GitHub Wiki.
- Create and maintain the wiki automatically as features are added.

### Release 7 – Private synchronization

- Secure peer-to-peer synchronization across platforms.
- Update onboarding and settings for P2P setup and privacy controls.

### Release 8 – Personalization and update experience

- Add an Update Party for future releases with a simple overview of new features.
- Add user-selected custom accent colours in onboarding and settings.
- Improve keyboard, accessibility, and high-contrast support.

### Ongoing quality backlog

- Automated update testing across all supported installers.
- Add optional video support. It can be disabled in settings to reduce bandwidth and mobile data usage.
- Broader localization and translation review.
- Release-health diagnostics, backup integrity checks, and crash-safe recovery.
