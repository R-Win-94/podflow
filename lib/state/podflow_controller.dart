import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb, listEquals;
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../l10n/strings.dart';
import '../models/app_settings.dart';
import '../models/country_catalog.dart';
import '../models/episode_item.dart';
import '../models/podcast_feed.dart';
import '../services/episode_download_service.dart';
import '../services/local_file_exists.dart';
import '../services/podflow_database.dart';
import '../services/podcast_search_service.dart';
import '../services/rss_feed_service.dart';
import '../services/settings_storage.dart';
import '../services/update_service.dart';
import '../services/user_data_export_service.dart';

enum UserDataImportMode { replace, merge }

class PodFlowController extends ChangeNotifier {
  final SettingsStorage _storage = SettingsStorage();
  final PodFlowDatabase _database = PodFlowDatabase();
  final PodcastSearchService _podcastSearchService = PodcastSearchService();
  final RssFeedService _rssService = RssFeedService();
  final EpisodeDownloadService _downloadService = EpisodeDownloadService();
  final AudioPlayer _audioPlayer = AudioPlayer();

  PodFlowSettings _settings = const PodFlowSettings();
  PodFlowStrings _strings = const PodFlowStrings(
    language: 'Deutsch',
    formality: FormalityStyle.personalDu,
  );
  List<PodcastFeed> _feeds = const [];
  List<EpisodeItem> _episodes = const [];
  bool _isLoaded = false;
  bool _shouldShowOnboarding = false;
  bool _isSyncingFeeds = false;
  bool _isClearingUserData = false;
  String? _lastFeedError;
  final List<EpisodeItem> _playQueue = [];
  final Map<String, double> _downloadProgress = {};
  final Map<String, DateTime> _lastDownloadProgressNotification = {};
  final Map<int, int> _positionSecondsByQueueIndex = {};
  final Map<int, int> _durationSecondsByQueueIndex = {};
  Duration _playbackPosition = Duration.zero;
  Duration? _playbackDuration;
  Duration? _sleepTimerRemaining;
  DateTime? _sleepTimerDeadline;
  Timer? _sleepTimer;
  Timer? _sleepTimerTicker;
  int? _activeQueueIndex;
  int? _lastSavedPositionSeconds;
  String? _lastPlaybackError;
  bool _isLoadingAudio = false;
  bool _isSavingPlaybackProgress = false;
  Timer? _updateCheckTimer;
  PodFlowUpdateInfo? _availableUpdate;

  PodFlowSettings get settings => _settings;
  PodFlowStrings get strings => _strings;
  List<PodcastFeed> get feeds =>
      _feeds.where((feed) => !feed.isSurprise).toList();
  PodcastFeed? feedById(String feedId) {
    for (final feed in _feeds) {
      if (feed.id == feedId) return feed;
    }
    return null;
  }

  List<EpisodeItem> get episodes => _episodes;
  bool get isLoaded => _isLoaded;
  bool get needsOnboarding => _shouldShowOnboarding;
  bool get isSyncingFeeds => _isSyncingFeeds;
  bool get supportsOfflineDownloads => !kIsWeb;
  String? get lastFeedError => _lastFeedError;
  AudioPlayer get audioPlayer => _audioPlayer;
  List<EpisodeItem> get playbackQueue => List.unmodifiable(_playQueue);
  EpisodeItem? get currentEpisode {
    final index = _audioPlayer.currentIndex ?? _activeQueueIndex;
    if (index == null || index < 0 || index >= _playQueue.length) return null;
    return _playQueue[index];
  }

  bool get isPlaying => _audioPlayer.playing;
  bool get isLoadingAudio => _isLoadingAudio;
  bool get hasPlayback => currentEpisode != null;
  bool get hasPreviousInQueue => (_audioPlayer.currentIndex ?? 0) > 0;
  bool get hasNextInQueue =>
      (_audioPlayer.currentIndex ?? 0) < _playQueue.length - 1;
  Duration get playbackPosition => _playbackPosition;
  Duration? get playbackDuration => _playbackDuration;
  Duration? get sleepTimerRemaining => _sleepTimerRemaining;
  String? get lastPlaybackError => _lastPlaybackError;
  PodFlowUpdateInfo? get availableUpdate => _availableUpdate;

  double? downloadProgressFor(String episodeId) => _downloadProgress[episodeId];

  Future<String?> exportUserData() async {
    final zip = await _createUserDataArchive();
    final fileName = _userDataExportFileName();
    return const UserDataExportService().save(zip, fileName);
  }

  Future<String?> shareUserData() async {
    final zip = await _createUserDataArchive();
    final fileName = _userDataExportFileName();
    return const UserDataExportService().share(zip, fileName);
  }

  Future<String?> saveUserData() async {
    final zip = await _createUserDataArchive();
    final fileName = _userDataExportFileName();
    return const UserDataExportService().save(zip, fileName);
  }

  Future<Uint8List> _createUserDataArchive() =>
      const UserDataExportService().createZip(
        settings: _settings,
        feeds: _feeds,
        episodes: _episodes,
      );

  String _userDataExportFileName() {
    final timestamp =
        DateTime.now().toIso8601String().replaceAll(':', '-').split('.').first;
    return 'podflow-nutzerdaten-$timestamp.zip';
  }

  bool get updateSearchSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.linux ||
          defaultTargetPlatform == TargetPlatform.android);

  bool get updateAutoInstallSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.linux);

  void _scheduleUpdateCheck() {
    _updateCheckTimer?.cancel();
    if (!updateSearchSupported || !_settings.updateCheckEnabled) return;
    Future<void>.microtask(checkForUpdate);
    _updateCheckTimer = Timer.periodic(
      const Duration(hours: 24),
      (_) => checkForUpdate(),
    );
  }

  Future<void> setUpdateCheckEnabled(bool enabled) async {
    await _updateAndPersist(
      _settings.copyWith(updateCheckEnabled: enabled),
    );
    if (enabled) {
      _scheduleUpdateCheck();
    } else {
      _updateCheckTimer?.cancel();
      _availableUpdate = null;
      notifyListeners();
    }
  }

  Future<void> setUpdateAutoInstall(bool enabled) async {
    await _updateAndPersist(
      _settings.copyWith(updateAutoInstall: enabled),
    );
  }

  Future<void> checkForUpdate({bool showNoUpdate = false}) async {
    if (!updateSearchSupported) return;
    try {
      final info = await PackageInfo.fromPlatform();
      final update = await checkForPodFlowUpdate(info.version);
      _availableUpdate = update;
      notifyListeners();
      if (update != null && _settings.updateAutoInstall) {
        final path = await downloadAndPreparePodFlowUpdate(update);
        if (path != null && defaultTargetPlatform == TargetPlatform.windows) {
          await executePodFlowUpdater(path);
        }
      }
    } catch (_) {
      if (showNoUpdate) rethrow;
    }
  }

  Future<void> openAvailableUpdate() async {
    final update = _availableUpdate;
    if (update == null) return;
    await openPodFlowRelease(update);
  }

  bool get hasExistingUserData =>
      _feeds.isNotEmpty ||
      _episodes.isNotEmpty ||
      _settings.onboardingCompleted;

  Future<UserDataImport?> pickUserDataImport() async {
    const service = UserDataExportService();
    final bytes = await service.pickAndReadArchive();
    if (bytes == null) return null;
    return service.readZip(bytes);
  }

  Future<void> importUserData(
    UserDataImport import,
    UserDataImportMode mode,
  ) async {
    const service = UserDataExportService();
    final restoredDownloads = await service.restoreDownloads(import);
    var episodes = import.episodes.map((episode) {
      final restoredPath = restoredDownloads[episode.id];
      return restoredPath == null
          ? episode
          : episode.copyWith(downloadPath: restoredPath);
    }).toList();

    if (mode == UserDataImportMode.replace) {
      await clearAllUserData();
    }

    await _storage.saveSettings(import.settings);
    _settings = import.settings;
    _strings = await PodFlowStrings.load(
      language: _settings.language,
      formality: _settings.formality,
      saxonDialect: _settings.saxonDialect,
    );

    for (final feed in import.feeds) {
      await _database.upsertFeed(feed);
    }
    if (mode == UserDataImportMode.replace) {
      await _database.upsertEpisodes(episodes);
    } else {
      await _database.upsertEpisodesPreservingUserState(episodes);
    }

    await reloadFromDatabase();
    _shouldShowOnboarding = false;
    notifyListeners();
  }

  bool canPlayEpisode(EpisodeItem episode) => _hasPlayableSource(episode);

  List<PodcastFeed> get favoriteFeeds => _feeds
      .where((f) => !f.isSurprise && _settings.isFavoriteFeedId(f.id))
      .toList();
  List<EpisodeItem> get inProgressEpisodes => sortEpisodes(
        _episodes.where(
          (episode) =>
              !episode.isCompleted &&
              episode.positionSeconds > 0 &&
              (episode.audioUrl != null || episode.downloadPath != null),
        ),
      );
  List<EpisodeItem> get downloadedEpisodes => sortEpisodes(
        _episodes.where((episode) => episode.downloadPath != null),
      );

  static const List<PodcastFeed> _defaultFeeds = [];
  static const List<EpisodeItem> _defaultEpisodes = [];

  List<EpisodeItem> sortEpisodes(
    Iterable<EpisodeItem> source, {
    bool? newestFirst,
  }) {
    final desc = newestFirst ?? _settings.sortNewestFirst;
    final list = source.toList();
    list.sort((a, b) {
      final cmp = a.publishedAtEpochMs.compareTo(b.publishedAtEpochMs);
      return desc ? -cmp : cmp;
    });
    return list;
  }

  List<EpisodeItem> activeEpisodesForBucket(
    EpisodeBucket bucket, {
    required bool newestFirst,
  }) {
    final limits = _settings.episodeLimitsByPodcast;
    final defaultLimit = _settings.defaultEpisodeLimit;

    final newestCandidates = sortEpisodes(
      _episodes.where((ep) {
        if (bucket == EpisodeBucket.favorites) {
          return ep.isFavorite || ep.bucket == EpisodeBucket.favorites;
        }
        if (ep.isCompleted) return false;
        if (ep.bucket != bucket) return false;
        if (bucket == EpisodeBucket.newEpisodes && ep.positionSeconds > 0) {
          return false;
        }
        return true;
      }),
      newestFirst: true,
    );

    final perPodcastCount = <String, int>{};
    final limited = <EpisodeItem>[];

    for (final ep in newestCandidates) {
      final limit = limits[ep.podcastName] ?? defaultLimit;
      if (limit != null) {
        final seen = perPodcastCount[ep.podcastName] ?? 0;
        if (seen >= limit) continue;
        perPodcastCount[ep.podcastName] = seen + 1;
      }
      limited.add(ep);
    }

    return sortEpisodes(limited, newestFirst: newestFirst);
  }

  List<EpisodeItem> newEpisodesFromFavoriteShows({
    required bool newestFirst,
  }) {
    if (_settings.favoriteFeedIds.isEmpty) return const [];

    final favFeedIds = _settings.favoriteFeedIds.toSet();
    final favFeedNames = _feeds
        .where((f) => favFeedIds.contains(f.id))
        .map((f) => f.title)
        .toSet();

    final limits = _settings.episodeLimitsByPodcast;
    final defaultLimit = _settings.defaultEpisodeLimit;

    final candidates = sortEpisodes(
      _episodes.where((ep) {
        final belongsToFavShow = favFeedIds.contains(ep.feedId) ||
            favFeedNames.contains(ep.podcastName);
        if (!belongsToFavShow) return false;
        if (ep.isCompleted) return false;
        if (ep.positionSeconds > 0) return false;
        return true;
      }),
      newestFirst: true,
    );

    final perPodcastCount = <String, int>{};
    final limited = <EpisodeItem>[];

    for (final ep in candidates) {
      final limit = limits[ep.podcastName] ?? defaultLimit;
      if (limit != null) {
        final seen = perPodcastCount[ep.podcastName] ?? 0;
        if (seen >= limit) continue;
        perPodcastCount[ep.podcastName] = seen + 1;
      }
      limited.add(ep);
    }

    return sortEpisodes(limited, newestFirst: newestFirst);
  }

  List<EpisodeItem> episodesForFeed(
    PodcastFeed feed, {
    bool? newestFirst,
  }) {
    final matching = _episodes.where(
      (e) => e.feedId == feed.id || e.podcastName == feed.title,
    );
    return sortEpisodes(matching, newestFirst: newestFirst);
  }

  List<EpisodeItem> surpriseEpisodes({required bool newestFirst}) {
    if (!_settings.surpriseListEnabled) return const [];

    final surpriseFeedIds =
        _feeds.where((feed) => feed.isSurprise).map((feed) => feed.id).toSet();
    final generatedByFeed = <String, EpisodeItem>{};
    for (final episode in _episodes.where(
      (episode) => surpriseFeedIds.contains(episode.feedId),
    )) {
      final current = generatedByFeed[episode.feedId];
      if (current == null ||
          episode.publishedAtEpochMs > current.publishedAtEpochMs) {
        generatedByFeed[episode.feedId] = episode;
      }
    }

    return sortEpisodes(
      generatedByFeed.values,
      newestFirst: newestFirst,
    );
  }

  Future<void> init() async {
    _settings = await _storage.loadSettings();
    await _configureAudioPlayer();
    final loadedStrings = await PodFlowStrings.load(
      language: _settings.language,
      formality: _settings.formality,
      saxonDialect: _settings.saxonDialect,
    );
    if (!loadedStrings.availableLanguages.contains(_settings.language)) {
      final fallbackLang = loadedStrings.availableLanguages.isNotEmpty
          ? loadedStrings.availableLanguages.first
          : 'Deutsch';
      _settings = _settings.copyWith(language: fallbackLang);
      await _storage.saveSettings(_settings);
    }
    _strings = loadedStrings.withConfig(
      language: _settings.language,
      formality: _settings.formality,
      saxonDialect: _settings.saxonDialect,
    );

    await _database.seedSampleDataIfEmpty(
      feeds: _defaultFeeds,
      episodes: _defaultEpisodes,
    );
    await reloadFromDatabase();
    _shouldShowOnboarding =
        !_settings.onboardingCompleted && _feeds.isEmpty && _episodes.isEmpty;

    _isLoaded = true;
    notifyListeners();

    if (_settings.updateCheckEnabled) {
      _scheduleUpdateCheck();
    }
    Future<void>.microtask(refreshAllFeeds);
  }

  Future<void> _configureAudioPlayer() async {
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.speech());
    }

    _audioPlayer.positionStream.listen((position) {
      _playbackPosition = position;
      final index = _audioPlayer.currentIndex ?? _activeQueueIndex;
      if (index != null) {
        _positionSecondsByQueueIndex[index] = position.inSeconds;
      }
      final episode = currentEpisode;
      if (!_isClearingUserData &&
          episode != null &&
          (position.inSeconds - (_lastSavedPositionSeconds ?? 0)).abs() >= 15) {
        unawaited(_persistPlaybackPosition());
      }
    });
    _audioPlayer.durationStream.listen((duration) {
      _playbackDuration = duration;
      final index = _audioPlayer.currentIndex ?? _activeQueueIndex;
      if (index != null && duration != null) {
        _durationSecondsByQueueIndex[index] = duration.inSeconds;
      }
      notifyListeners();
    });
    _audioPlayer.currentIndexStream.listen((index) {
      final previousIndex = _activeQueueIndex;
      if (!_isClearingUserData &&
          previousIndex != null &&
          index != null &&
          index > previousIndex &&
          previousIndex < _playQueue.length) {
        final previousEpisode = _playQueue[previousIndex];
        final durationSeconds = _durationSecondsByQueueIndex[previousIndex] ??
            previousEpisode.durationSeconds;
        final positionSeconds =
            _positionSecondsByQueueIndex[previousIndex] ?? 0;
        if (durationSeconds > 0 &&
            positionSeconds >= (durationSeconds * 0.96).round()) {
          unawaited(
            updateEpisodeProgress(
              episodeId: previousEpisode.id,
              positionSeconds: durationSeconds,
              durationSeconds: durationSeconds,
              isCompleted: true,
            ),
          );
        }
      }
      _activeQueueIndex = index;
      _playbackPosition = _audioPlayer.position;
      _playbackDuration = _audioPlayer.duration;
      _lastSavedPositionSeconds = _playbackPosition.inSeconds;
      notifyListeners();
    });
    _audioPlayer.playerStateStream.listen((state) {
      if (!_isClearingUserData &&
          state.processingState == ProcessingState.completed) {
        final episode = currentEpisode;
        final durationSeconds =
            _playbackDuration?.inSeconds ?? episode?.durationSeconds ?? 0;
        if (episode != null && durationSeconds > 0) {
          unawaited(
            updateEpisodeProgress(
              episodeId: episode.id,
              positionSeconds: durationSeconds,
              durationSeconds: durationSeconds,
              isCompleted: true,
            ),
          );
        }
      }
      notifyListeners();
    });
    _audioPlayer.playbackEventStream.listen(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {
        _lastPlaybackError = error.toString();
        _isLoadingAudio = false;
        notifyListeners();
      },
    );
  }

  Future<void> reloadFromDatabase() async {
    _feeds = await _database.getAllFeeds();
    _episodes = await _database.getAllEpisodes();
    notifyListeners();
  }

  Future<void> reloadEpisodesFromDatabase() async {
    if (!_isLoaded) return;
    _episodes = await _database.getAllEpisodes();
    notifyListeners();
  }

  bool _hasPlayableSource(EpisodeItem episode) {
    final path = episode.downloadPath;
    if (path != null && localFileExists(path)) return true;
    final uri = Uri.tryParse(episode.audioUrl?.trim() ?? '');
    return uri != null && (uri.isScheme('http') || uri.isScheme('https'));
  }

  AudioSource _audioSourceFor(EpisodeItem episode) {
    final artworkUrl = episode.artworkUrl?.trim() ?? '';
    final artworkUri = Uri.tryParse(artworkUrl);
    final mediaItem = MediaItem(
      id: episode.id,
      album: episode.podcastName,
      artist: episode.podcastName,
      title: episode.title,
      artUri: artworkUri != null && artworkUri.hasScheme ? artworkUri : null,
    );
    final downloadPath = episode.downloadPath;
    if (downloadPath != null && localFileExists(downloadPath)) {
      return AudioSource.file(downloadPath, tag: mediaItem);
    }

    final uri = Uri.tryParse(episode.audioUrl?.trim() ?? '');
    if (uri == null || (!uri.isScheme('http') && !uri.isScheme('https'))) {
      throw FormatException(
        _strings.tr('Für diese Episode gibt es keine Audio-Datei.'),
      );
    }
    return AudioSource.uri(uri, tag: mediaItem);
  }

  Future<void> playEpisode(
    EpisodeItem episode, {
    Iterable<EpisodeItem>? queue,
  }) async {
    _lastPlaybackError = null;
    final candidates =
        (queue ?? _episodes).where(_hasPlayableSource).toList(growable: true);
    if (!candidates.any((item) => item.id == episode.id)) {
      if (!_hasPlayableSource(episode)) {
        throw FormatException(
          _strings.tr('Für diese Episode gibt es keine Audio-Datei.'),
        );
      }
      candidates.insert(0, episode);
    }

    final startIndex = candidates.indexWhere((item) => item.id == episode.id);
    if (startIndex < 0) {
      throw StateError(
        _strings.tr(
          'Die Episode konnte nicht in die Warteschlange geladen werden.',
        ),
      );
    }

    _isLoadingAudio = true;
    notifyListeners();
    try {
      await _persistPlaybackPosition();
      _positionSecondsByQueueIndex.clear();
      _durationSecondsByQueueIndex.clear();
      _playQueue
        ..clear()
        ..addAll(candidates);
      _activeQueueIndex = startIndex;
      final sources = _playQueue.map(_audioSourceFor).toList();
      final initialPosition = Duration(
        seconds: episode.isCompleted ? 0 : episode.positionSeconds,
      );
      await _audioPlayer.setAudioSource(
        ConcatenatingAudioSource(children: sources),
        initialIndex: startIndex,
        initialPosition: initialPosition,
      );
      await _audioPlayer.setSpeed(_settings.playbackSpeed);
      _playbackPosition = initialPosition;
      _playbackDuration = _audioPlayer.duration;
      _lastSavedPositionSeconds = initialPosition.inSeconds;
      if (!kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS)) {
        final session = await AudioSession.instance;
        await session.setActive(true);
      }
      _isLoadingAudio = false;
      notifyListeners();
      _startPlayback();
    } catch (error) {
      _lastPlaybackError = error.toString();
      _isLoadingAudio = false;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> playAll(Iterable<EpisodeItem> episodes) async {
    final playable = episodes.where(_hasPlayableSource).toList();
    if (playable.isEmpty) {
      throw FormatException(_strings.tr('Keine Episoden vorhanden.'));
    }
    await playEpisode(playable.first, queue: playable);
  }

  Future<void> toggleEpisodePlayback(
    EpisodeItem episode, {
    Iterable<EpisodeItem>? queue,
  }) async {
    if (currentEpisode?.id == episode.id) {
      await togglePlayback();
    } else {
      await playEpisode(episode, queue: queue);
    }
  }

  Future<void> togglePlayback() async {
    if (currentEpisode == null) return;
    if (_audioPlayer.playing) {
      await pausePlayback();
      return;
    }
    if (_audioPlayer.processingState == ProcessingState.completed) {
      await _audioPlayer.seek(Duration.zero);
    }
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      final session = await AudioSession.instance;
      await session.setActive(true);
    }
    _startPlayback();
  }

  void _startPlayback() {
    _lastPlaybackError = null;
    unawaited(_playAndReportErrors());
  }

  Future<void> _playAndReportErrors() async {
    try {
      await _audioPlayer.play();
    } catch (error) {
      _lastPlaybackError = error.toString();
      _isLoadingAudio = false;
      notifyListeners();
    }
  }

  Future<void> pausePlayback() async {
    await _audioPlayer.pause();
    await _persistPlaybackPosition();
  }

  Future<void> skipBy(Duration offset) async {
    final duration = _playbackDuration;
    var target = _audioPlayer.position + offset;
    if (target < Duration.zero) target = Duration.zero;
    if (duration != null && target > duration) target = duration;
    await _audioPlayer.seek(target);
    _playbackPosition = target;
    await _persistPlaybackPosition();
    notifyListeners();
  }

  Future<void> seekTo(Duration position) async {
    final duration = _playbackDuration;
    var target = position < Duration.zero ? Duration.zero : position;
    if (duration != null && target > duration) target = duration;
    await _audioPlayer.seek(target);
    _playbackPosition = target;
    await _persistPlaybackPosition();
    notifyListeners();
  }

  Future<void> playPrevious() async {
    if (hasPreviousInQueue) {
      await _audioPlayer.seekToPrevious();
    } else {
      await _audioPlayer.seek(Duration.zero);
    }
  }

  Future<void> playNext() async {
    if (hasNextInQueue) {
      await _audioPlayer.seekToNext();
    }
  }

  Future<void> setPlaybackSpeed(double speed) async {
    if (speed < 0.5 || speed > 3.0 || _settings.playbackSpeed == speed) return;
    await _audioPlayer.setSpeed(speed);
    await _updateAndPersist(_settings.copyWith(playbackSpeed: speed));
  }

  void setSleepTimer(Duration? duration) {
    _sleepTimer?.cancel();
    _sleepTimerTicker?.cancel();
    _sleepTimer = null;
    _sleepTimerTicker = null;
    _sleepTimerDeadline = null;
    _sleepTimerRemaining = null;

    if (duration != null && duration > Duration.zero) {
      _sleepTimerDeadline = DateTime.now().add(duration);
      _sleepTimerRemaining = duration;
      _sleepTimer = Timer(duration, () {
        unawaited(pausePlayback());
        setSleepTimer(null);
      });
      _sleepTimerTicker = Timer.periodic(const Duration(seconds: 1), (_) {
        final deadline = _sleepTimerDeadline;
        if (deadline == null) return;
        _sleepTimerRemaining = deadline.difference(DateTime.now());
        if (_sleepTimerRemaining! < Duration.zero) {
          _sleepTimerRemaining = Duration.zero;
        }
        notifyListeners();
      });
    }
    notifyListeners();
  }

  Future<void> downloadEpisode(EpisodeItem episode) async {
    if (_isClearingUserData) {
      throw StateError('Nutzerdaten werden gerade gelöscht.');
    }
    if (_downloadProgress.containsKey(episode.id)) return;
    _downloadProgress[episode.id] = 0;
    _lastDownloadProgressNotification[episode.id] =
        DateTime.now().subtract(const Duration(seconds: 1));
    notifyListeners();
    try {
      final path = await _downloadService.download(
        episode,
        onProgress: (progress) {
          if (progress != null) {
            _downloadProgress[episode.id] = progress.clamp(0, 1).toDouble();
            final now = DateTime.now();
            final lastNotification =
                _lastDownloadProgressNotification[episode.id];
            if (lastNotification == null ||
                now.difference(lastNotification) >=
                    const Duration(milliseconds: 250)) {
              _lastDownloadProgressNotification[episode.id] = now;
              notifyListeners();
            }
          }
        },
      );
      await _database.updateEpisodeDownloadPath(
        episodeId: episode.id,
        downloadPath: path,
      );
      _replaceEpisode(
        episode.id,
        episode.copyWith(downloadPath: path),
      );
    } catch (_) {
      _downloadProgress.remove(episode.id);
      _lastDownloadProgressNotification.remove(episode.id);
      notifyListeners();
      rethrow;
    }
    _downloadProgress.remove(episode.id);
    _lastDownloadProgressNotification.remove(episode.id);
    notifyListeners();
  }

  Future<void> removeEpisodeDownload(EpisodeItem episode) async {
    final downloadPath = episode.downloadPath;
    if (downloadPath == null) return;
    await _downloadService.delete(downloadPath);
    await _database.updateEpisodeDownloadPath(
      episodeId: episode.id,
      downloadPath: null,
    );
    _replaceEpisode(
      episode.id,
      episode.copyWith(clearDownloadPath: true),
    );
    notifyListeners();
  }

  void _replaceEpisode(String episodeId, EpisodeItem updated) {
    final episodeIndex = _episodes.indexWhere((item) => item.id == episodeId);
    if (episodeIndex >= 0) _episodes[episodeIndex] = updated;
    final queueIndex = _playQueue.indexWhere((item) => item.id == episodeId);
    if (queueIndex >= 0) _playQueue[queueIndex] = updated;
  }

  Future<void> _persistPlaybackPosition({bool notify = true}) async {
    if (_isSavingPlaybackProgress) return;
    final episode = currentEpisode;
    if (episode == null) return;
    _isSavingPlaybackProgress = true;
    try {
      final totalSeconds =
          _playbackDuration?.inSeconds ?? episode.durationSeconds;
      final completed = totalSeconds > 0 &&
          _playbackPosition.inSeconds >= (totalSeconds * 0.96).round();
      final savedPosition = completed
          ? totalSeconds
          : totalSeconds > 0
              ? _playbackPosition.inSeconds.clamp(0, totalSeconds)
              : _playbackPosition.inSeconds.clamp(0, 864000);
      var bucket = episode.bucket;
      if (completed && bucket == EpisodeBucket.newEpisodes) {
        bucket = episode.isFavorite
            ? EpisodeBucket.favorites
            : EpisodeBucket.surprise;
        await _database.updateEpisodeBucket(
          episodeId: episode.id,
          bucket: bucket,
        );
      }
      await _database.updateEpisodeProgress(
        episodeId: episode.id,
        positionSeconds: savedPosition,
        durationSeconds: totalSeconds,
        isCompleted: completed,
      );
      final updated = episode.copyWith(
        positionSeconds: savedPosition,
        durationSeconds: totalSeconds,
        isCompleted: completed,
        bucket: bucket,
      );
      _replaceEpisode(episode.id, updated);
      _lastSavedPositionSeconds = savedPosition;
      if (notify) notifyListeners();
    } finally {
      _isSavingPlaybackProgress = false;
    }
  }

  Future<bool> addOrRefreshFeed(
    String feedUrl, {
    int? episodeLimit,
    bool applyExplicitLimit = false,
  }) async {
    if (_isClearingUserData) {
      throw StateError('Nutzerdaten werden gerade gelöscht.');
    }
    _isSyncingFeeds = true;
    _lastFeedError = null;
    notifyListeners();

    try {
      final trimmedUrl = feedUrl.trim();
      final existing = _feeds.cast<PodcastFeed?>().firstWhere(
            (f) => f?.feedUrl == trimmedUrl,
            orElse: () => null,
          );

      final int? effectiveLimit = applyExplicitLimit
          ? episodeLimit
          : (existing != null
              ? _settings.episodeLimitFor(existing.title)
              : (episodeLimit ?? _settings.defaultEpisodeLimit));

      final parsed = await _rssService.fetchAndParse(
        feedUrl: trimmedUrl,
        existingFeedId: existing?.id,
        episodeLimit: effectiveLimit,
      );

      await _database.upsertFeed(parsed.feed);

      final updatedLimits =
          Map<String, int>.from(_settings.episodeLimitsByPodcast);
      if (applyExplicitLimit) {
        if (effectiveLimit != null && effectiveLimit > 0) {
          updatedLimits[parsed.feed.title] = effectiveLimit;
        } else {
          updatedLimits.remove(parsed.feed.title);
        }
        _settings = _settings.copyWith(episodeLimitsByPodcast: updatedLimits);
        await _storage.saveSettings(_settings);
      }

      await _database.upsertEpisodesPreservingUserState(parsed.episodes);
      _isSyncingFeeds = false;
      await reloadFromDatabase();
      return true;
    } catch (e) {
      _lastFeedError = e.toString();
      _isSyncingFeeds = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> refreshSingleFeed(String feedId) async {
    final target = _feeds.cast<PodcastFeed?>().firstWhere(
          (f) => f?.id == feedId,
          orElse: () => null,
        );
    if (target == null) return false;
    final effectiveLimit = _settings.episodeLimitFor(target.title);
    return addOrRefreshFeed(
      target.feedUrl,
      episodeLimit: effectiveLimit,
      applyExplicitLimit: _settings.hasCustomEpisodeLimit(target.title),
    );
  }

  Future<void> deleteFeed(String feedId) async {
    final target = _feeds.cast<PodcastFeed?>().firstWhere(
          (f) => f?.id == feedId,
          orElse: () => null,
        );
    await _database.deleteFeed(feedId);
    final updatedLimits =
        Map<String, int>.from(_settings.episodeLimitsByPodcast);
    if (target != null) {
      updatedLimits.remove(target.title);
    }
    final updatedFavFeeds =
        _settings.favoriteFeedIds.where((id) => id != feedId).toList();
    _settings = _settings.copyWith(
      episodeLimitsByPodcast: updatedLimits,
      favoriteFeedIds: updatedFavFeeds,
    );
    await _storage.saveSettings(_settings);
    await reloadFromDatabase();
  }

  Future<List<String>> _syncSurpriseList() async {
    final oldSurpriseFeeds = _feeds.where((feed) => feed.isSurprise).toList();
    if (!_settings.surpriseListEnabled || _settings.surpriseTopics.isEmpty) {
      for (final feed in oldSurpriseFeeds) {
        await _database.deleteFeed(feed.id);
      }
      return const [];
    }

    final errors = <String>[];
    final languages = <String>{
      _settings.language,
      ..._settings.surpriseLanguages,
    }.toList();
    final subscribedUrls = _feeds
        .where((feed) => !feed.isSurprise)
        .map((feed) => feed.feedUrl)
        .toSet();
    final candidatesByUrl = <String, PodcastSearchResult>{};
    final searchLimit =
        (_settings.surprisePodcastCount * 4).clamp(20, 200).toInt();

    for (final language in languages) {
      final countryCode = _countryForPodcastLanguage(language);
      for (final topic in _settings.surpriseTopics) {
        try {
          final results = await _podcastSearchService.search(
            topic,
            countryCode: countryCode,
            limit: searchLimit,
          );
          for (final result in results) {
            if (!subscribedUrls.contains(result.feedUrl)) {
              candidatesByUrl.putIfAbsent(result.feedUrl, () => result);
            }
          }
        } catch (error) {
          errors.add('$topic ($language): $error');
        }
      }
    }

    final candidates = candidatesByUrl.values.toList()..shuffle(Random());
    final selectedFeedIds = <String>{};
    final selectedTitles = <String>{};
    final attemptLimit = min(
      candidates.length,
      _settings.surprisePodcastCount * 3,
    );
    for (final candidate in candidates.take(attemptLimit)) {
      if (selectedFeedIds.length >= _settings.surprisePodcastCount) break;
      final normalizedTitle = candidate.title.trim().toLowerCase();
      if (selectedTitles.contains(normalizedTitle)) continue;

      try {
        final existing = oldSurpriseFeeds.cast<PodcastFeed?>().firstWhere(
              (feed) => feed?.feedUrl == candidate.feedUrl,
              orElse: () => null,
            );
        final parsed = await _rssService.fetchAndParse(
          feedUrl: candidate.feedUrl,
          existingFeedId: existing?.id,
        );
        if (parsed.episodes.isEmpty) continue;

        final episodes = [...parsed.episodes]..sort((a, b) {
            if (a.publishedAtEpochMs <= 0 && b.publishedAtEpochMs <= 0) {
              return 0;
            }
            if (a.publishedAtEpochMs <= 0) return 1;
            if (b.publishedAtEpochMs <= 0) return -1;
            return b.publishedAtEpochMs.compareTo(a.publishedAtEpochMs);
          });
        final latest = episodes.first.copyWith(bucket: EpisodeBucket.surprise);
        await _database.upsertFeed(parsed.feed.copyWith(isSurprise: true));
        await _database.upsertEpisodesPreservingUserState(
          [latest],
          matchAcrossFeeds: false,
        );
        selectedFeedIds.add(parsed.feed.id);
        selectedTitles.add(normalizedTitle);
      } catch (error) {
        errors.add('${candidate.title}: $error');
      }
    }

    for (final feed in oldSurpriseFeeds) {
      if (!selectedFeedIds.contains(feed.id)) {
        await _database.deleteFeed(feed.id);
      }
    }
    return errors;
  }

  String _countryForPodcastLanguage(String language) {
    switch (language) {
      case 'English(UK)':
        return 'GB';
      case 'Francais':
        return 'FR';
      case 'Säggssch':
      case 'Deutsch':
        return 'DE';
      case 'Español':
        return 'ES';
      case 'Italiano':
        return 'IT';
      case 'Português':
        return 'PT';
      case 'Nederlands':
        return 'NL';
      case '日本語':
        return 'JP';
      default:
        return 'US';
    }
  }

  Future<void> refreshSurpriseList() async {
    if (!_isLoaded || _isSyncingFeeds) return;
    _isSyncingFeeds = true;
    _lastFeedError = null;
    notifyListeners();
    try {
      final errors = await _syncSurpriseList();
      _lastFeedError = errors.isEmpty ? null : errors.join(' | ');
    } catch (error) {
      _lastFeedError = 'Überraschungsliste: $error';
    } finally {
      _isSyncingFeeds = false;
      await reloadFromDatabase();
    }
  }

  Future<void> toggleFavoriteFeed(String feedId) async {
    final updated = List<String>.from(_settings.favoriteFeedIds);
    if (updated.contains(feedId)) {
      updated.remove(feedId);
    } else {
      updated.add(feedId);
    }
    await _updateAndPersist(_settings.copyWith(favoriteFeedIds: updated));
  }

  Future<void> refreshAllFeeds() async {
    if (_isClearingUserData) return;
    _isSyncingFeeds = true;
    _lastFeedError = null;
    notifyListeners();

    final errors = <String>[];
    try {
      for (final feed in _feeds.where((feed) => !feed.isSurprise)) {
        if (feed.feedUrl.contains('example.invalid')) continue;
        try {
          final effectiveLimit = _settings.episodeLimitFor(feed.title);
          final parsed = await _rssService.fetchAndParse(
            feedUrl: feed.feedUrl,
            existingFeedId: feed.id,
            episodeLimit: effectiveLimit,
          );
          await _database.upsertFeed(parsed.feed);
          await _database.upsertEpisodesPreservingUserState(parsed.episodes);
        } catch (e) {
          errors.add('${feed.title}: $e');
        }
      }

      try {
        errors.addAll(await _syncSurpriseList());
      } catch (error) {
        errors.add('Überraschungsliste: $error');
      }
      _lastFeedError = errors.isEmpty ? null : errors.join(' | ');
    } finally {
      _isSyncingFeeds = false;
      await reloadFromDatabase();
    }
  }

  Future<void> upsertFeed(PodcastFeed feed) async {
    await _database.upsertFeed(feed);
    if (feed.episodeLimit != null && feed.episodeLimit! > 0) {
      final updatedLimits =
          Map<String, int>.from(_settings.episodeLimitsByPodcast)
            ..[feed.title] = feed.episodeLimit!;
      _settings = _settings.copyWith(episodeLimitsByPodcast: updatedLimits);
      await _storage.saveSettings(_settings);
    }
    await reloadFromDatabase();
  }

  Future<void> upsertEpisodes(List<EpisodeItem> newEpisodes) async {
    await _database.upsertEpisodesPreservingUserState(newEpisodes);
    await reloadFromDatabase();
  }

  Future<void> toggleEpisodeFavorite(String episodeId) async {
    final index = _episodes.indexWhere((e) => e.id == episodeId);
    if (index == -1) return;
    final current = _episodes[index];
    final nextSaved = !current.isFavorite;
    final nextBucket = nextSaved
        ? EpisodeBucket.favorites
        : (current.isCompleted
            ? EpisodeBucket.surprise
            : EpisodeBucket.newEpisodes);

    await _database.updateEpisodeFavorite(
      episodeId: episodeId,
      isFavorite: nextSaved,
      bucket: nextBucket,
    );
    await reloadEpisodesFromDatabase();
  }

  Future<void> updateEpisodeProgress({
    required String episodeId,
    required int positionSeconds,
    int? durationSeconds,
    bool? isCompleted,
  }) async {
    final index = _episodes.indexWhere((e) => e.id == episodeId);
    if (index == -1) return;
    final current = _episodes[index];
    final totalSec = durationSeconds ?? current.durationSeconds;
    final clampedPos = totalSec > 0
        ? positionSeconds.clamp(0, totalSec)
        : positionSeconds.clamp(0, 864000);
    final completed = isCompleted ??
        (totalSec > 0 && clampedPos >= (totalSec * 0.96).round());

    await _database.updateEpisodeProgress(
      episodeId: episodeId,
      positionSeconds: completed ? totalSec : clampedPos,
      durationSeconds: totalSec,
      isCompleted: completed,
    );

    if (completed && current.bucket == EpisodeBucket.newEpisodes) {
      final fallbackBucket =
          current.isFavorite ? EpisodeBucket.favorites : EpisodeBucket.surprise;
      await _database.updateEpisodeBucket(
        episodeId: episodeId,
        bucket: fallbackBucket,
      );
    } else if (!completed &&
        current.bucket != EpisodeBucket.favorites &&
        current.bucket != EpisodeBucket.surprise) {
      await _database.updateEpisodeBucket(
        episodeId: episodeId,
        bucket: EpisodeBucket.newEpisodes,
      );
    }

    await reloadEpisodesFromDatabase();
  }

  Future<void> toggleEpisodeCompleted(String episodeId) async {
    final index = _episodes.indexWhere((e) => e.id == episodeId);
    if (index == -1) return;
    final current = _episodes[index];
    final nextCompleted = !current.isCompleted;
    await updateEpisodeProgress(
      episodeId: episodeId,
      positionSeconds: nextCompleted ? current.durationSeconds : 0,
      durationSeconds: current.durationSeconds,
      isCompleted: nextCompleted,
    );
  }

  Future<void> _updateAndPersist(PodFlowSettings next) async {
    _settings = next;
    _strings = _strings.withConfig(
      language: _settings.language,
      formality: _settings.formality,
      saxonDialect: _settings.saxonDialect,
    );
    notifyListeners();
    await _storage.saveSettings(_settings);
  }

  Future<void> setLanguage(String language) async {
    if (_settings.language == language) return;
    final previousDefaultRegion =
        PodFlowSettings.defaultRegionForLanguage(_settings.language);
    final nextRegion = _settings.regionCode == previousDefaultRegion
        ? PodFlowSettings.defaultRegionForLanguage(language)
        : _settings.regionCode;

    final nextMotherLanguage = chartLanguageForUiLanguage(language);
    final previousMotherLanguage =
        chartLanguageForUiLanguage(_settings.language);
    final chartLanguages = _settings.chartLanguages
        .where((selected) =>
            selected != previousMotherLanguage && selected != language)
        .toList()
      ..remove(nextMotherLanguage);
    await _updateAndPersist(
      _settings.copyWith(
        language: language,
        saxonDialect: language == 'Deutsch' ? _settings.saxonDialect : false,
        regionCode: nextRegion,
        surpriseLanguages: _settings.surpriseLanguages
            .where((selected) => selected != language)
            .toList(),
        chartLanguages: chartLanguages,
      ),
    );
    await _refreshSurpriseAfterSettingsChange();
  }

  Future<void> setSurpriseListEnabled(bool enabled) async {
    if (_settings.surpriseListEnabled == enabled) return;
    await _updateAndPersist(
      _settings.copyWith(surpriseListEnabled: enabled),
    );
    await _refreshSurpriseAfterSettingsChange();
  }

  Future<void> setSurpriseTopics(List<String> topics) async {
    final cleaned = <String>[];
    for (final topic in topics) {
      final value = topic.trim();
      if (value.isNotEmpty &&
          !cleaned.any(
            (existing) => existing.toLowerCase() == value.toLowerCase(),
          )) {
        cleaned.add(value);
      }
    }
    if (listEquals(cleaned, _settings.surpriseTopics)) return;
    await _updateAndPersist(_settings.copyWith(surpriseTopics: cleaned));
    await _refreshSurpriseAfterSettingsChange();
  }

  Future<void> setSurpriseLanguages(List<String> languages) async {
    final cleaned = <String>[];
    for (final language in languages) {
      if (language != _settings.language && !cleaned.contains(language)) {
        cleaned.add(language);
      }
    }
    if (listEquals(cleaned, _settings.surpriseLanguages)) return;
    await _updateAndPersist(
      _settings.copyWith(surpriseLanguages: cleaned),
    );
    await _refreshSurpriseAfterSettingsChange();
  }

  Future<void> setChartLanguages(List<String> languages) async {
    final cleaned = <String>[];
    for (final language in languages) {
      if (!cleaned.contains(language)) cleaned.add(language);
    }
    if (listEquals(cleaned, _settings.chartLanguages)) return;
    await _updateAndPersist(_settings.copyWith(chartLanguages: cleaned));
  }

  Future<void> setSurprisePodcastCount(int count) async {
    if (count < 1 || count > 50 || count == _settings.surprisePodcastCount) {
      return;
    }
    await _updateAndPersist(
      _settings.copyWith(surprisePodcastCount: count),
    );
    await _refreshSurpriseAfterSettingsChange();
  }

  Future<void> _refreshSurpriseAfterSettingsChange() async {
    if (_isLoaded) await refreshSurpriseList();
  }

  Future<void> setFormality(FormalityStyle formality) async {
    if (_settings.formality == formality) return;
    await _updateAndPersist(_settings.copyWith(formality: formality));
  }

  Future<void> setSaxonDialect(bool enabled) async {
    if (_settings.language != 'Deutsch') return;
    if (_settings.saxonDialect == enabled) return;
    await _updateAndPersist(_settings.copyWith(saxonDialect: enabled));
  }

  Future<void> setRegionCode(String regionCode) async {
    final cleaned = regionCode.trim();
    if (cleaned.isEmpty || _settings.regionCode == cleaned) return;
    await _updateAndPersist(_settings.copyWith(regionCode: cleaned));
  }

  Future<void> setListenerProfile(ListenerProfile profile) async {
    if (_settings.listenerProfile == profile) return;
    await _updateAndPersist(_settings.copyWith(listenerProfile: profile));
  }

  Future<void> setSeedColor(Color color) async {
    if (_settings.seedColor == color) return;
    await _updateAndPersist(_settings.copyWith(seedColor: color));
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_settings.themeMode == mode) return;
    await _updateAndPersist(_settings.copyWith(themeMode: mode));
  }

  Future<void> setSortNewestFirst(bool newestFirst) async {
    if (_settings.sortNewestFirst == newestFirst) return;
    await _updateAndPersist(_settings.copyWith(sortNewestFirst: newestFirst));
  }

  Future<void> setDefaultEpisodeLimit(int? limit) async {
    if (limit == null || limit <= 0) {
      await _updateAndPersist(
        _settings.copyWith(clearDefaultEpisodeLimit: true),
      );
    } else {
      await _updateAndPersist(
        _settings.copyWith(defaultEpisodeLimit: limit),
      );
    }
    await reloadEpisodesFromDatabase();
  }

  Future<void> setEpisodeLimit(String podcastKey, int? limit) async {
    final updated = Map<String, int>.from(_settings.episodeLimitsByPodcast);
    if (limit == null || limit <= 0) {
      updated.remove(podcastKey);
      await _database.updateFeedEpisodeLimit(
        podcastKey,
        _settings.defaultEpisodeLimit,
      );
    } else {
      updated[podcastKey] = limit;
      await _database.updateFeedEpisodeLimit(podcastKey, limit);
    }
    await _updateAndPersist(
        _settings.copyWith(episodeLimitsByPodcast: updated));
    await reloadEpisodesFromDatabase();
  }

  Future<void> completeOnboarding({
    List<String>? surpriseTopics,
    List<String>? surpriseLanguages,
    String? regionCode,
    List<String>? chartLanguages,
  }) async {
    if (!_shouldShowOnboarding) return;
    _shouldShowOnboarding = false;
    final motherLanguage = chartLanguageForUiLanguage(_settings.language);
    final selectedChartLanguages = <String>{motherLanguage};
    if (chartLanguages != null) {
      selectedChartLanguages.addAll(chartLanguages);
    }
    await _updateAndPersist(
      _settings.copyWith(
        onboardingCompleted: true,
        surpriseTopics: surpriseTopics,
        surpriseLanguages: surpriseLanguages,
        regionCode: regionCode,
        chartLanguages: selectedChartLanguages.toList(),
      ),
    );
    Future<void>.microtask(refreshSurpriseList);
  }

  Future<void> clearAllUserData() async {
    if (_isSyncingFeeds) {
      throw StateError('Warte, bis die Feed-Aktualisierung abgeschlossen ist.');
    }
    if (_downloadProgress.isNotEmpty) {
      throw StateError(
          'Warte, bis die laufenden Downloads abgeschlossen sind.');
    }

    _isClearingUserData = true;
    try {
      _sleepTimer?.cancel();
      _sleepTimerTicker?.cancel();
      _sleepTimer = null;
      _sleepTimerTicker = null;
      _sleepTimerDeadline = null;
      _sleepTimerRemaining = null;
      _playQueue.clear();
      _downloadProgress.clear();
      _lastDownloadProgressNotification.clear();
      _positionSecondsByQueueIndex.clear();
      _durationSecondsByQueueIndex.clear();
      _activeQueueIndex = null;
      await _audioPlayer.stop();
      await _downloadService.deleteAllDownloads();
      await _database.clearAllUserData();
      await _storage.deleteSettings();

      _settings = const PodFlowSettings();
      _strings = _strings.withConfig(
        language: _settings.language,
        formality: _settings.formality,
        saxonDialect: _settings.saxonDialect,
      );
      _feeds = const [];
      _episodes = const [];
      _playbackPosition = Duration.zero;
      _playbackDuration = null;
      _lastSavedPositionSeconds = null;
      _lastFeedError = null;
      _lastPlaybackError = null;
      _shouldShowOnboarding = true;
      notifyListeners();
    } finally {
      _isClearingUserData = false;
    }
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    _sleepTimerTicker?.cancel();
    _updateCheckTimer?.cancel();
    unawaited(_disposeResources());
    super.dispose();
  }

  Future<void> _disposeResources() async {
    await _persistPlaybackPosition(notify: false);
    await _audioPlayer.dispose();
    _podcastSearchService.dispose();
    _downloadService.dispose();
    _rssService.dispose();
    await _database.close();
  }
}
