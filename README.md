# PodFlow

English | [Deutsch](README.de.md)

> [!NOTE]
> **PodFlow is vibecoded:** It has been developed, tested, and shaped through an iterative dialogue with AI assistance, including GitHub Copilot. The project is growing step by step; the roadmap shows what is complete and what is still ahead.

A calm, privacy-focused podcast player. Feeds and playback state stay on your device; fetching feeds, searching, and streaming require an internet connection.

## What the app can do today

- **Manage feeds:** Add, subscribe to, refresh, favourite, and remove podcasts using RSS or Atom URLs.
- **Discover podcasts:** Search Apple iTunes and subscribe to search results.
- **Organise episodes:** Browse new, saved, in-progress, and downloaded episodes. Favourite episodes or move them to a manually curated Surprise List.
- **Local storage:** Feeds, episodes, settings, favourites, playback progress, and downloads are stored locally. Feed refreshes preserve user state (`is_favorite`, progress, `is_completed`, and bucket) as well as existing download paths.
- **Play audio:** Stream episodes or play downloads, pause and resume, move through a queue, skip, and adjust playback speed. Progress is saved, and a sleep timer is available.
- **Listen offline:** Download individual episodes and remove downloads later.
- **Background playback:** Android and iOS are configured for media notifications and background controls.
- **Personalise the app:** Set the accent colour, language (German, Saxon (`Säggssch`), English (UK), French), formality (informal or formal address), region, sort order, and default or podcast-specific episode limits.
- **Cross-platform foundation:** Flutter with a Windows desktop implementation for audio and SQLite, plus platform-specific integrations for Android and iOS.

The Surprise List is currently just a manually populated bucket. Random episode selection based on the user's language is not available yet. Cloud sync, backup and export, and third-party account integrations are also not implemented.

## Technology

- **Framework:** Flutter
- **Database:** SQLite via `sqflite_common_ffi`
- **Feed import:** `rss_dart` and `http` for RSS and Atom
- **Audio:** `just_audio`, `just_audio_windows`, `just_audio_background`, and `audio_session`
- **Local files and settings:** `path_provider` and local app storage

## Getting started

You need the Flutter SDK version specified in `pubspec.yaml`. Windows desktop builds also require Visual Studio Build Tools.

```bash
flutter pub get
flutter run -d windows
```

## Roadmap

### Before Release 1 / Release 1 – First release

- [x] Complete localization and fix incorrect or inconsistent translations.
- Add an onboarding page for new users.
- Hide the current Surprise List from the interface. It may later become the basis for random episodes in the user's language.
- Publish PodFlow as the first release.

### Release 2 – Second release

- Add backup and export for locally stored data.
- Publish the second release.

### Release 3 – Third release

- Implement network sync for user data.
- Publish the third release.

### Release 4 / Later

- Integrate third-party accounts as an optional way to sync.
