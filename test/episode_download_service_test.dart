import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:podflow/models/episode_item.dart';
import 'package:podflow/services/episode_download_service.dart';

void main() {
  late Directory tempDirectory;
  late EpisodeDownloadService downloadService;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp('podflow-download-');
  });

  tearDown(() async {
    downloadService.dispose();
    await tempDirectory.delete(recursive: true);
  });

  test('downloads an episode to a local file and deletes it', () async {
    final service = EpisodeDownloadService(
      directory: tempDirectory,
      client: MockClient(
        (_) async => http.Response.bytes(
          [1, 2, 3, 4],
          200,
          headers: const {'content-length': '4'},
        ),
      ),
    );
    downloadService = service;
    const episode = EpisodeItem(
      id: 'episode-1',
      podcastName: 'Podcast',
      title: 'Episode',
      durationLabel: '',
      releaseCycleHint: '',
      bucket: EpisodeBucket.newEpisodes,
      audioUrl: 'https://example.com/audio.mp3',
    );
    final progress = <double>[];

    final path = await service.download(
      episode,
      onProgress: (value) {
        if (value != null) progress.add(value);
      },
    );

    expect(await File(path).readAsBytes(), [1, 2, 3, 4]);
    expect(progress, contains(1));
    await service.delete(path);
    expect(await File(path).exists(), isFalse);
  });

  test('rejects unsuccessful audio responses', () async {
    final service = EpisodeDownloadService(
      directory: tempDirectory,
      client: MockClient((_) async => http.Response('', 503)),
    );
    downloadService = service;
    const episode = EpisodeItem(
      id: 'episode-1',
      podcastName: 'Podcast',
      title: 'Episode',
      durationLabel: '',
      releaseCycleHint: '',
      bucket: EpisodeBucket.newEpisodes,
      audioUrl: 'https://example.com/audio.mp3',
    );

    await expectLater(
      service.download(episode),
      throwsA(isA<http.ClientException>()),
    );
    expect(
      await Directory('${tempDirectory.path}${Platform.pathSeparator}downloads')
          .exists(),
      isTrue,
    );
    expect(
      await Directory('${tempDirectory.path}${Platform.pathSeparator}downloads')
          .list()
          .toList(),
      isEmpty,
    );
  });

  test('removes partial files when a server returns an empty audio body',
      () async {
    final service = EpisodeDownloadService(
      directory: tempDirectory,
      client: MockClient((_) async => http.Response('', 200)),
    );
    downloadService = service;
    const episode = EpisodeItem(
      id: 'episode-1',
      podcastName: 'Podcast',
      title: 'Episode',
      durationLabel: '',
      releaseCycleHint: '',
      bucket: EpisodeBucket.newEpisodes,
      audioUrl: 'https://example.com/audio.mp3',
    );

    await expectLater(
      service.download(episode),
      throwsA(isA<FormatException>()),
    );
    final files = await Directory(
      '${tempDirectory.path}${Platform.pathSeparator}downloads',
    ).list().toList();
    expect(files, isEmpty);
  });

  test('deletes the complete app download directory', () async {
    final service = EpisodeDownloadService(directory: tempDirectory);
    downloadService = service;
    final downloadDirectory = Directory(
      '${tempDirectory.path}${Platform.pathSeparator}downloads',
    );
    await downloadDirectory.create();
    final file = File(
      '${downloadDirectory.path}${Platform.pathSeparator}saved.mp3',
    );
    await file.writeAsBytes([1, 2, 3]);

    await service.deleteAllDownloads();

    expect(await downloadDirectory.exists(), isFalse);
  });
}
