import 'package:material_ui/material_ui.dart';

enum FormalityStyle {
  personalDu,
  formalSie,
}

enum ListenerProfile {
  beginner,
  standard,
  pro,
}

class PodFlowSettings {
  final String language;
  final FormalityStyle formality;
  final String regionCode;
  final ListenerProfile listenerProfile;
  final Color seedColor;
  final ThemeMode themeMode;
  final int? defaultEpisodeLimit;
  final Map<String, int> episodeLimitsByPodcast;
  final bool sortNewestFirst;
  final List<String> favoriteFeedIds;
  final double playbackSpeed;

  const PodFlowSettings({
    this.language = 'Deutsch',
    this.formality = FormalityStyle.personalDu,
    this.regionCode = 'DE',
    this.listenerProfile = ListenerProfile.standard,
    this.seedColor = const Color(0xFF1B8A5A),
    this.themeMode = ThemeMode.system,
    this.defaultEpisodeLimit = 1,
    this.episodeLimitsByPodcast = const {},
    this.sortNewestFirst = true,
    this.favoriteFeedIds = const [],
    this.playbackSpeed = 1.0,
  });

  static String defaultRegionForLanguage(String language) {
    if (language == 'Säggssch') return 'SN';
    if (language == 'English(UK)') return 'the UK';
    if (language == 'Francais') return 'FR';
    return 'DE';
  }

  int? episodeLimitFor(String podcastKey) =>
      episodeLimitsByPodcast[podcastKey] ?? defaultEpisodeLimit;

  bool hasCustomEpisodeLimit(String podcastKey) =>
      episodeLimitsByPodcast.containsKey(podcastKey);

  bool isFavoriteFeedId(String feedId) => favoriteFeedIds.contains(feedId);

  PodFlowSettings copyWith({
    String? language,
    FormalityStyle? formality,
    String? regionCode,
    ListenerProfile? listenerProfile,
    Color? seedColor,
    ThemeMode? themeMode,
    int? defaultEpisodeLimit,
    bool clearDefaultEpisodeLimit = false,
    Map<String, int>? episodeLimitsByPodcast,
    bool? sortNewestFirst,
    List<String>? favoriteFeedIds,
    double? playbackSpeed,
  }) {
    return PodFlowSettings(
      language: language ?? this.language,
      formality: formality ?? this.formality,
      regionCode: regionCode ?? this.regionCode,
      listenerProfile: listenerProfile ?? this.listenerProfile,
      seedColor: seedColor ?? this.seedColor,
      themeMode: themeMode ?? this.themeMode,
      defaultEpisodeLimit: clearDefaultEpisodeLimit
          ? null
          : (defaultEpisodeLimit ?? this.defaultEpisodeLimit),
      episodeLimitsByPodcast:
          episodeLimitsByPodcast ?? this.episodeLimitsByPodcast,
      sortNewestFirst: sortNewestFirst ?? this.sortNewestFirst,
      favoriteFeedIds: favoriteFeedIds ?? this.favoriteFeedIds,
      playbackSpeed: playbackSpeed ?? this.playbackSpeed,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'language': language,
      'formality': formality.name,
      'regionCode': regionCode,
      'listenerProfile': listenerProfile.name,
      'seedColor': seedColor.toARGB32(),
      'themeMode': themeMode.name,
      'defaultEpisodeLimit': defaultEpisodeLimit,
      'episodeLimitsByPodcast': episodeLimitsByPodcast,
      'sortNewestFirst': sortNewestFirst,
      'favoriteFeedIds': favoriteFeedIds,
      'playbackSpeed': playbackSpeed,
    };
  }

  factory PodFlowSettings.fromJson(Map<String, dynamic> json) {
    final rawLimits = json['episodeLimitsByPodcast'];
    final parsedLimits = <String, int>{};
    if (rawLimits is Map) {
      for (final entry in rawLimits.entries) {
        final value = entry.value;
        if (value is int && value > 0) {
          parsedLimits[entry.key.toString()] = value;
        }
      }
    }

    int? parsedDefaultLimit = 1;
    if (json.containsKey('defaultEpisodeLimit')) {
      final rawDefault = json['defaultEpisodeLimit'];
      if (rawDefault == null) {
        parsedDefaultLimit = null;
      } else if (rawDefault is int && rawDefault > 0) {
        parsedDefaultLimit = rawDefault;
      }
    }

    String parsedLanguage = 'Deutsch';
    final rawLang = json['language'] ?? json['speechStyle'];
    if (rawLang is String && rawLang.trim().isNotEmpty) {
      switch (rawLang) {
        case 'german':
        case 'informalDu':
        case 'formalSie':
          parsedLanguage = 'Deutsch';
          break;
        case 'english':
          parsedLanguage = 'English(UK)';
          break;
        case 'saxony':
        case 'saxonyPreview':
          parsedLanguage = 'Säggssch';
          break;
        default:
          parsedLanguage = rawLang.trim();
      }
    }

    FormalityStyle parsedFormality = FormalityStyle.values.firstWhere(
      (e) => e.name == json['formality'],
      orElse: () => FormalityStyle.personalDu,
    );
    if (json['formality'] == null && json['speechStyle'] == 'formalSie') {
      parsedFormality = FormalityStyle.formalSie;
    }

    final rawRegion = json['regionCode'];
    final parsedRegion = (rawRegion is String && rawRegion.trim().isNotEmpty)
        ? rawRegion.trim()
        : defaultRegionForLanguage(parsedLanguage);

    final parsedSortNewestFirst =
        json['sortNewestFirst'] is bool ? json['sortNewestFirst'] as bool : true;
    final rawPlaybackSpeed = json['playbackSpeed'];
    final parsedPlaybackSpeed = rawPlaybackSpeed is num &&
            rawPlaybackSpeed >= 0.5 &&
            rawPlaybackSpeed <= 3.0
        ? rawPlaybackSpeed.toDouble()
        : 1.0;

    final rawFavFeeds = json['favoriteFeedIds'];
    final parsedFavFeeds = <String>[];
    if (rawFavFeeds is List) {
      for (final id in rawFavFeeds) {
        if (id is String && id.trim().isNotEmpty && !parsedFavFeeds.contains(id)) {
          parsedFavFeeds.add(id.trim());
        }
      }
    }

    return PodFlowSettings(
      language: parsedLanguage,
      formality: parsedFormality,
      regionCode: parsedRegion,
      listenerProfile: ListenerProfile.values.firstWhere(
        (e) => e.name == json['listenerProfile'],
        orElse: () => ListenerProfile.standard,
      ),
      seedColor: Color(
        json['seedColor'] is int ? json['seedColor'] as int : 0xFF1B8A5A,
      ),
      themeMode: ThemeMode.values.firstWhere(
        (e) => e.name == json['themeMode'],
        orElse: () => ThemeMode.system,
      ),
      defaultEpisodeLimit: parsedDefaultLimit,
      episodeLimitsByPodcast: parsedLimits,
      sortNewestFirst: parsedSortNewestFirst,
      favoriteFeedIds: parsedFavFeeds,
      playbackSpeed: parsedPlaybackSpeed,
    );
  }
}
