# PodFlow

English | [Deutsch](README.de.md)

> [!NOTE]
> **PodFlow is vibecoded:** It has been developed, tested, and shaped through an iterative dialogue with AI assistance, including GitHub Copilot. The project is growing step by step; the roadmap shows what is complete and what is still ahead.

A calm, privacy-focused podcast player. Feeds and playback state stay on your device; fetching feeds, searching, and streaming require an internet connection.

## What the app can do today

- **Manage feeds:** Add, subscribe to, refresh, favourite, and remove podcasts using RSS or Atom URLs. Podcast details provide subscribe and unsubscribe controls, and episode details link back to their podcast.
- **Discover podcasts:** Search Apple iTunes and subscribe to search results.
- **Organise episodes:** Browse new, saved, in-progress, and downloaded episodes. Mark in-progress episodes as played, and play a whole home section as a queue in the selected sort order.
- **Local storage:** Feeds, episodes, settings, favourites, playback progress, and downloads are stored locally. Feed refreshes preserve user state (`is_favorite`, progress, `is_completed`, and bucket) as well as existing download paths.
- **First run and data controls:** A guided onboarding appears for an empty library. An advanced settings section can remove all local user data.
- **Play audio:** Stream episodes or play downloads, pause and resume, move through a queue, skip, and adjust playback speed. Progress is saved, and a sleep timer is available.
- **Listen offline:** Download individual episodes and remove downloads later.
- **Background playback:** Android and iOS are configured for media notifications and background controls.
- **Linux audio:** Linux desktop playback uses `just_audio_media_kit` and the bundled Media Kit libraries.
- **Personalise the app:** Set the accent colour, language (German, Saxon (`Säggssch`), English (UK), French), formality (informal or formal address), region, sort order, and default or podcast-specific episode limits. Configure or disable the Surprise List by topic, additional podcast languages, and number of podcasts (1–50, default 3).
- **Cross-platform foundation:** Flutter desktop builds for Windows, Linux, and macOS, plus platform-specific integrations for Android, iOS, and iPadOS.

When refreshed, the Surprise List finds random podcasts matching the selected topics in the primary and additional languages, showing each podcast's latest episode. These discovered podcasts do not appear as regular subscriptions. Cloud sync, backup and export, and third-party account integrations are also not implemented.

## Technology

- **Framework:** Flutter
- **Database:** SQLite via `sqflite_common_ffi`
- **Feed import:** `rss_dart` and `http` for RSS and Atom
- **Audio:** `just_audio`, `just_audio_windows`, `just_audio_media_kit`, `media_kit_libs_linux`, `just_audio_background`, and `audio_session`
- **Local files and settings:** `path_provider` and local app storage

## Release builds

The initial GitHub release includes Windows x64/ARM64 installers and Linux x86_64/ARM64 AppImage and Flatpak packages. Android, macOS, iOS, and iPadOS builds are deferred until their signing secrets and certificates are available. See [docs/release.md](docs/release.md) for details.

## Getting started

You need the Flutter SDK version specified in `pubspec.yaml`. Windows desktop builds also require Visual Studio Build Tools.

```bash
flutter pub get
flutter run -d windows
```

## Roadmap

### Before Release 1 / Release 1 – First release

- [x] Complete localization and fix incorrect or inconsistent translations.
- [x] Add an onboarding page for new users.
- [x] Make the Surprise List configurable by topic, language, and podcast count.
- Publish PodFlow as the first release.

### Release 2 – Second release

- Add backup and export for locally stored data.
- Publish the second release.

### Release 3 – Third release

- Implement network sync for user data.
- Publish the third release.

### Release 4 / Later

- Integrate third-party accounts as an optional way to sync.
