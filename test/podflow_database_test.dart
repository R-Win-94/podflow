import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:podflow/models/episode_item.dart';
import 'package:podflow/models/podcast_feed.dart';
import 'package:podflow/services/podflow_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDirectory;
  late PodFlowDatabase database;

  setUp(() async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    tempDirectory = await Directory.systemTemp.createTemp('podflow-db-test-');
    database = PodFlowDatabase(
      databasePath: '${tempDirectory.path}${Platform.pathSeparator}test.db',
    );
  });

  tearDown(() async {
    await database.close();
    await tempDirectory.delete(recursive: true);
    debugDefaultTargetPlatformOverride = null;
  });

  test('refreshing a feed preserves its episodes and playback state', () async {
    const feed = PodcastFeed(
      id: 'feed-1',
      title: 'Podcast',
      feedUrl: 'https://example.com/feed.xml',
      updatedAtEpochMs: 1,
    );
    const episode = EpisodeItem(
      id: 'episode-1',
      feedId: 'feed-1',
      podcastName: 'Podcast',
      title: 'Episode',
      durationLabel: '30 Min.',
      releaseCycleHint: 'wöchentlich',
      bucket: EpisodeBucket.favorites,
      isFavorite: true,
      positionSeconds: 417,
      durationSeconds: 1800,
      isCompleted: false,
    );
    const completedEpisode = EpisodeItem(
      id: 'episode-2',
      feedId: 'feed-1',
      podcastName: 'Podcast',
      title: 'Completed episode',
      durationLabel: '20 Min.',
      releaseCycleHint: 'wöchentlich',
      bucket: EpisodeBucket.surprise,
      positionSeconds: 1200,
      durationSeconds: 1200,
      isCompleted: true,
    );

    await database.upsertFeed(feed);
    await database.upsertEpisodes([episode, completedEpisode]);

    await database.upsertFeed(
      feed.copyWith(
        title: 'Podcast aktualisiert',
        updatedAtEpochMs: 2,
      ),
    );

    final episodes = await database.getAllEpisodes();
    expect(episodes, hasLength(2));
    final inProgress = episodes.singleWhere((item) => item.id == episode.id);
    expect(inProgress.isFavorite, isTrue);
    expect(inProgress.positionSeconds, 417);
    expect(inProgress.isCompleted, isFalse);
    expect(inProgress.bucket, EpisodeBucket.favorites);

    final completed =
        episodes.singleWhere((item) => item.id == completedEpisode.id);
    expect(completed.positionSeconds, 1200);
    expect(completed.isCompleted, isTrue);
  });
}
