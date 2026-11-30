# PodFlow

A calm, privacy-focused cross-platform podcast player built with **Flutter**, **SQLite (`sqflite_common_ffi`)**, and **`rss_dart`**.

---

## ✨ Features & Concept

- **Calm, Distraction-Free Listening:** Focused playback and clean feed organization tailored for everyday listening.
- **Privacy-First Local Storage:** Feeds, episodes, playback positions, favorites and user settings are stored locally on the device without cloud lock-in.
- **Local Network Data Sync** for multidevice scenarios
- Optional Third Party Account Support: Youtube integration, storage providers for sync
- Podcast search using large public databases
- **Episode Buckets & Organization:** Structured episode management across buckets (`newEpisodes`, `favorites`) as well as per-podcast episode limits and sorting options.
- **Localization & Personalization:** Configurable language, formality style, theme mode, seed color, and listener profile.

---

## 🛠️ Tech Stack

- **Framework:** Flutter (Desktop & Cross-Platform)
- **Local Database:** SQLite via `sqflite_common_ffi` (`podflow.db`)
- **Feed Parsing:** `rss_dart` & `http`
- **Audio & Session:** `just_audio` & `audio_session`
- **UI & Preferences:** `material_ui`, `path`, `path_provider`, and local settings storage

---


## 🚀 Getting Started

### Prerequisites

- Flutter SDK (`sdk: ^3.6.0`)
- Platform build tools for your target (e.g., Visual Studio Build Tools on Windows)

### Install & Run

```bash
flutter pub get
flutter run -d windows
```

---

## 📌 Current Development Status

- **Build & Dependencies:** Resolved `pubspec.yaml` dependency constraints (`sqflite_common_ffi`, `flutter` SDK, `path`) for Windows desktop builds.
- **State Preservation:** Implemented title/feed/podcast matching in `PodFlowDatabase.upsertEpisodesPreservingUserState` to update feed metadata while keeping user state (`is_favorite`, `position_seconds`, `is_completed`, `bucket`) intact.
- **In Progress:** Investigating a state reset edge case during repeated feed refreshes (`fav` / `completed` counts reverting after a subsequent refresh cycle).
