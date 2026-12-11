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
      downloadPath: 'local/path/episode-1.mp3',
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
    await database.upsertEpisodesPreservingUserState([
      const EpisodeItem(
        id: 'refreshed-episode-1',
        feedId: 'feed-1',
        podcastName: 'Podcast aktualisiert',
        title: 'Episode',
        durationLabel: '31 Min.',
        releaseCycleHint: 'wöchentlich',
        bucket: EpisodeBucket.newEpisodes,
        audioUrl: 'https://example.com/episode-1-new.mp3',
      ),
      const EpisodeItem(
        id: 'refreshed-episode-2',
        feedId: 'feed-1',
        podcastName: 'Podcast aktualisiert',
        title: 'Completed episode',
        durationLabel: '21 Min.',
        releaseCycleHint: 'wöchentlich',
        bucket: EpisodeBucket.newEpisodes,
        audioUrl: 'https://example.com/episode-2-new.mp3',
      ),
    ]);

    final episodes = await database.getAllEpisodes();
    expect(episodes, hasLength(2));
    final inProgress = episodes.singleWhere((item) => item.id == episode.id);
    expect(inProgress.isFavorite, isTrue);
    expect(inProgress.positionSeconds, 417);
    expect(inProgress.isCompleted, isFalse);
    expect(inProgress.bucket, EpisodeBucket.favorites);
    expect(inProgress.downloadPath, 'local/path/episode-1.mp3');
    expect(inProgress.podcastName, 'Podcast aktualisiert');
    expect(inProgress.durationLabel, '31 Min.');

    final completed =
        episodes.singleWhere((item) => item.id == completedEpisode.id);
    expect(completed.positionSeconds, 1200);
    expect(completed.isCompleted, isTrue);
  });

  test('surprise feeds persist separately from matching subscribed episodes',
      () async {
    const subscribedFeed = PodcastFeed(
      id: 'subscribed-feed',
      title: 'Subscribed podcast',
      feedUrl: 'https://example.com/subscribed.xml',
      updatedAtEpochMs: 1,
    );
    const surpriseFeed = PodcastFeed(
      id: 'surprise-feed',
      title: 'Surprise podcast',
      feedUrl: 'https://example.com/surprise.xml',
      updatedAtEpochMs: 1,
      isSurprise: true,
    );
    const subscribedEpisode = EpisodeItem(
      id: 'subscribed-episode',
      feedId: 'subscribed-feed',
      podcastName: 'Subscribed podcast',
      title: 'Same title',
      durationLabel: '30 Min.',
      releaseCycleHint: 'wöchentlich',
      bucket: EpisodeBucket.favorites,
      isFavorite: true,
    );
    const surpriseEpisode = EpisodeItem(
      id: 'surprise-episode',
      feedId: 'surprise-feed',
      podcastName: 'Surprise podcast',
      title: 'Same title',
      durationLabel: '20 Min.',
      releaseCycleHint: 'wöchentlich',
      bucket: EpisodeBucket.surprise,
    );

    await database.upsertFeed(subscribedFeed);
    await database.upsertFeed(surpriseFeed);
    await database.upsertEpisode(subscribedEpisode);
    await database.upsertEpisodesPreservingUserState(
      [surpriseEpisode],
      matchAcrossFeeds: false,
    );

    final feeds = await database.getAllFeeds();
    expect(feeds.singleWhere((feed) => feed.id == 'surprise-feed').isSurprise,
        isTrue);

    final episodes = await database.getAllEpisodes();
    expect(episodes, hasLength(2));
    expect(
      episodes
          .singleWhere((episode) => episode.id == 'subscribed-episode')
          .isFavorite,
      isTrue,
    );
    expect(
      episodes
          .singleWhere((episode) => episode.id == 'surprise-episode')
          .feedId,
      'surprise-feed',
    );
  });

  test('clearing user data removes all feeds and episodes', () async {
    const feed = PodcastFeed(
      id: 'feed-to-clear',
      title: 'Podcast',
      feedUrl: 'https://example.com/feed.xml',
      updatedAtEpochMs: 1,
    );
    const episode = EpisodeItem(
      id: 'episode-to-clear',
      feedId: 'feed-to-clear',
      podcastName: 'Podcast',
      title: 'Episode',
      durationLabel: '30 Min.',
      releaseCycleHint: 'wöchentlich',
      bucket: EpisodeBucket.newEpisodes,
    );
    await database.upsertFeed(feed);
    await database.upsertEpisode(episode);

    await database.clearAllUserData();

    expect(await database.getAllFeeds(), isEmpty);
    expect(await database.getAllEpisodes(), isEmpty);
  });
}
