enum EpisodeBucket {
  newEpisodes,
  favorites,
  surprise,
}

class EpisodeItem {
  final String id;
  final String feedId;
  final String podcastName;
  final String title;
  final String durationLabel;
  final String releaseCycleHint;
  final EpisodeBucket bucket;
  final bool isFavorite;
  final String? audioUrl;
  final int publishedAtEpochMs;
  final String? artworkUrl;
  final String summary;
  final int positionSeconds;
  final int durationSeconds;
  final bool isCompleted;
  final String? downloadPath;

  const EpisodeItem({
    required this.id,
    this.feedId = '',
    required this.podcastName,
    required this.title,
    required this.durationLabel,
    required this.releaseCycleHint,
    required this.bucket,
    this.isFavorite = false,
    this.audioUrl,
    this.publishedAtEpochMs = 0,
    this.artworkUrl,
    this.summary = '',
    this.positionSeconds = 0,
    this.durationSeconds = 0,
    this.isCompleted = false,
    this.downloadPath,
  });

  double get progressFraction {
    if (isCompleted) return 1.0;
    if (durationSeconds <= 0) return 0.0;
    return (positionSeconds / durationSeconds).clamp(0.0, 1.0);
  }

  EpisodeItem copyWith({
    String? feedId,
    String? podcastName,
    String? title,
    String? durationLabel,
    String? releaseCycleHint,
    EpisodeBucket? bucket,
    bool? isFavorite,
    String? audioUrl,
    int? publishedAtEpochMs,
    String? artworkUrl,
    bool clearArtworkUrl = false,
    String? summary,
    int? positionSeconds,
    int? durationSeconds,
    bool? isCompleted,
    String? downloadPath,
    bool clearDownloadPath = false,
  }) {
    return EpisodeItem(
      id: id,
      feedId: feedId ?? this.feedId,
      podcastName: podcastName ?? this.podcastName,
      title: title ?? this.title,
      durationLabel: durationLabel ?? this.durationLabel,
      releaseCycleHint: releaseCycleHint ?? this.releaseCycleHint,
      bucket: bucket ?? this.bucket,
      isFavorite: isFavorite ?? this.isFavorite,
      audioUrl: audioUrl ?? this.audioUrl,
      publishedAtEpochMs: publishedAtEpochMs ?? this.publishedAtEpochMs,
      artworkUrl: clearArtworkUrl ? null : (artworkUrl ?? this.artworkUrl),
      summary: summary ?? this.summary,
      positionSeconds: positionSeconds ?? this.positionSeconds,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      isCompleted: isCompleted ?? this.isCompleted,
      downloadPath:
          clearDownloadPath ? null : (downloadPath ?? this.downloadPath),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'feed_id': feedId,
      'podcast_name': podcastName,
      'title': title,
      'duration_label': durationLabel,
      'release_cycle_hint': releaseCycleHint,
      'bucket': bucket.name,
      'is_favorite': isFavorite ? 1 : 0,
      'audio_url': audioUrl,
      'published_at_ms': publishedAtEpochMs,
      'artwork_url': artworkUrl,
      'summary': summary,
      'position_seconds': positionSeconds,
      'duration_seconds': durationSeconds,
      'is_completed': isCompleted ? 1 : 0,
      'download_path': downloadPath,
    };
  }

  factory EpisodeItem.fromMap(Map<String, Object?> map) {
    final bucketName = map['bucket'] as String?;
    final parsedBucket = EpisodeBucket.values.firstWhere(
      (b) => b.name == bucketName,
      orElse: () => EpisodeBucket.newEpisodes,
    );

    return EpisodeItem(
      id: (map['id'] as String?) ?? '',
      feedId: (map['feed_id'] as String?) ?? '',
      podcastName: (map['podcast_name'] as String?) ?? '',
      title: (map['title'] as String?) ?? '',
      durationLabel: (map['duration_label'] as String?) ?? '',
      releaseCycleHint:
          (map['release_cycle_hint'] as String?) ?? 'unregelmäßig',
      bucket: parsedBucket,
      isFavorite: ((map['is_favorite'] as int?) ?? 0) == 1,
      audioUrl: map['audio_url'] as String?,
      publishedAtEpochMs: (map['published_at_ms'] as int?) ?? 0,
      artworkUrl: map['artwork_url'] as String?,
      summary: (map['summary'] as String?) ?? '',
      positionSeconds: (map['position_seconds'] as int?) ?? 0,
      durationSeconds: (map['duration_seconds'] as int?) ?? 0,
      isCompleted: ((map['is_completed'] as int?) ?? 0) == 1,
      downloadPath: map['download_path'] as String?,
    );
  }
}
