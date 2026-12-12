import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:podflow/models/app_settings.dart';
import 'package:podflow/models/episode_item.dart';
import 'package:podflow/models/podcast_feed.dart';
import 'package:podflow/services/user_data_export_service.dart';

void main() {
  test('creates a ZIP export containing settings, feeds and episodes', () async {
    const settings = PodFlowSettings();
    const feeds = <PodcastFeed>[
      PodcastFeed(
        id: 'feed-1',
        title: 'Test Podcast',
        feedUrl: 'https://example.com/feed.xml',
        updatedAtEpochMs: 123,
      ),
    ];
    const episodes = <EpisodeItem>[
      EpisodeItem(
        id: 'episode-1',
        feedId: 'feed-1',
        podcastName: 'Test Podcast',
        title: 'Test Episode',
        durationLabel: '30 min',
        releaseCycleHint: 'weekly',
        bucket: EpisodeBucket.newEpisodes,
      ),
    ];

    final zip = await const UserDataExportService().createZip(
      settings: settings,
      feeds: feeds,
      episodes: episodes,
    );

    expect(zip.take(4).toList(), orderedEquals([0x50, 0x4B, 0x03, 0x04]));
    final archive = ZipDecoder().decodeBytes(zip);
    final file = archive.findFile('podflow/user-data.json');
    expect(file, isNotNull);
    expect(utf8.decode(file!.content as List<int>), contains('"app": "PodFlow"'));

    final imported =
        await const UserDataExportService().readZip(zip);
    expect(imported, isNotNull);
    expect(imported!.settings.language, 'Deutsch');
    expect(imported.feeds, hasLength(1));
    expect(imported.episodes, hasLength(1));
  });
}
