class PodcastFeed {
  final String id;
  final String title;
  final String feedUrl;
  final String releaseCycleHint;
  final int? episodeLimit;
  final int updatedAtEpochMs;
  final String? artworkUrl;
  final String description;
  final bool isSurprise;

  const PodcastFeed({
    required this.id,
    required this.title,
    required this.feedUrl,
    this.releaseCycleHint = 'unregelmäßig',
    this.episodeLimit,
    required this.updatedAtEpochMs,
    this.artworkUrl,
    this.description = '',
    this.isSurprise = false,
  });

  PodcastFeed copyWith({
    String? title,
    String? feedUrl,
    String? releaseCycleHint,
    int? episodeLimit,
    bool clearEpisodeLimit = false,
    int? updatedAtEpochMs,
    String? artworkUrl,
    bool clearArtworkUrl = false,
    String? description,
    bool? isSurprise,
  }) {
    return PodcastFeed(
      id: id,
      title: title ?? this.title,
      feedUrl: feedUrl ?? this.feedUrl,
      releaseCycleHint: releaseCycleHint ?? this.releaseCycleHint,
      episodeLimit:
          clearEpisodeLimit ? null : (episodeLimit ?? this.episodeLimit),
      updatedAtEpochMs: updatedAtEpochMs ?? this.updatedAtEpochMs,
      artworkUrl: clearArtworkUrl ? null : (artworkUrl ?? this.artworkUrl),
      description: description ?? this.description,
      isSurprise: isSurprise ?? this.isSurprise,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'title': title,
      'feed_url': feedUrl,
      'release_cycle_hint': releaseCycleHint,
      'episode_limit': episodeLimit,
      'updated_at_ms': updatedAtEpochMs,
      'artwork_url': artworkUrl,
      'description': description,
      'is_surprise': isSurprise ? 1 : 0,
    };
  }

  factory PodcastFeed.fromMap(Map<String, Object?> map) {
    final rawLimit = map['episode_limit'];
    return PodcastFeed(
      id: (map['id'] as String?) ?? '',
      title: (map['title'] as String?) ?? '',
      feedUrl: (map['feed_url'] as String?) ?? '',
      releaseCycleHint:
          (map['release_cycle_hint'] as String?) ?? 'unregelmäßig',
      episodeLimit: rawLimit is int ? rawLimit : null,
      updatedAtEpochMs: (map['updated_at_ms'] as int?) ?? 0,
      artworkUrl: map['artwork_url'] as String?,
      description: (map['description'] as String?) ?? '',
      isSurprise: ((map['is_surprise'] as int?) ?? 0) == 1,
    );
  }
}
