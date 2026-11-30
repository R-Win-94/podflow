import 'package:material_ui/material_ui.dart';
import '../l10n/strings.dart';
import '../models/app_settings.dart';
import '../models/episode_item.dart';
import '../models/podcast_feed.dart';
import '../services/podflow_database.dart';
import '../services/rss_feed_service.dart';
import '../services/settings_storage.dart';

class PodFlowController extends ChangeNotifier {
  final SettingsStorage _storage = SettingsStorage();
  final PodFlowDatabase _database = PodFlowDatabase();
  final RssFeedService _rssService = RssFeedService();

  PodFlowSettings _settings = const PodFlowSettings();
  PodFlowStrings _strings = const PodFlowStrings(
    language: 'Deutsch',
    formality: FormalityStyle.personalDu,
  );
  List<PodcastFeed> _feeds = const [];
  List<EpisodeItem> _episodes = const [];
  bool _isLoaded = false;
  bool _isSyncingFeeds = false;
  String? _lastFeedError;

  PodFlowSettings get settings => _settings;
  PodFlowStrings get strings => _strings;
  List<PodcastFeed> get feeds => _feeds;
  List<EpisodeItem> get episodes => _episodes;
  bool get isLoaded => _isLoaded;
  bool get isSyncingFeeds => _isSyncingFeeds;
  String? get lastFeedError => _lastFeedError;

  List<PodcastFeed> get favoriteFeeds =>
      _feeds.where((f) => _settings.isFavoriteFeedId(f.id)).toList();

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

  Future<void> init() async {
    _settings = await _storage.loadSettings();
    final loadedStrings = await PodFlowStrings.load(
      language: _settings.language,
      formality: _settings.formality,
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
    );

    await _database.seedSampleDataIfEmpty(
      feeds: _defaultFeeds,
      episodes: _defaultEpisodes,
    );
    await reloadFromDatabase();

    _isLoaded = true;
    notifyListeners();

    Future<void>.microtask(refreshAllFeeds);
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

  Future<bool> addOrRefreshFeed(
    String feedUrl, {
    int? episodeLimit,
    bool applyExplicitLimit = false,
  }) async {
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
    final updatedLimits = Map<String, int>.from(_settings.episodeLimitsByPodcast);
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
    if (_feeds.isEmpty) return;
    _isSyncingFeeds = true;
    _lastFeedError = null;
    notifyListeners();

    final errors = <String>[];
    for (final feed in _feeds) {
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

    _lastFeedError = errors.isEmpty ? null : errors.join(' | ');
    _isSyncingFeeds = false;
    await reloadFromDatabase();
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

  Future<void> moveEpisodeToSurprise(String episodeId) async {
    final index = _episodes.indexWhere((e) => e.id == episodeId);
    if (index == -1) return;

    await _database.updateEpisodeBucket(
      episodeId: episodeId,
      bucket: EpisodeBucket.surprise,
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

    await _updateAndPersist(
      _settings.copyWith(
        language: language,
        regionCode: nextRegion,
      ),
    );
  }

  Future<void> setFormality(FormalityStyle formality) async {
    if (_settings.formality == formality) return;
    await _updateAndPersist(_settings.copyWith(formality: formality));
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
    await _updateAndPersist(_settings.copyWith(episodeLimitsByPodcast: updated));
    await reloadEpisodesFromDatabase();
  }

  @override
  void dispose() {
    _rssService.dispose();
    _database.close();
    super.dispose();
  }
}


