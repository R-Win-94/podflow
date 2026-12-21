import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../models/app_settings.dart';
import '../models/episode_item.dart';
import '../models/podcast_feed.dart';
import 'user_data_export_delivery.dart';

class UserDataExportService {
  const UserDataExportService();

  Future<UserDataImport?> readZip(Uint8List bytes) async {
    try {
      final archive = ZipDecoder().decodeBytes(bytes);
      final dataFile = archive.findFile('podflow/user-data.json');
      if (dataFile == null) return null;
      final decoded = jsonDecode(utf8.decode(dataFile.content as List<int>));
      if (decoded is! Map<String, dynamic>) return null;
      if (decoded['app'] != 'PodFlow' || decoded['formatVersion'] != 1) {
        return null;
      }

      final settingsMap = decoded['settings'];
      final settings = settingsMap is Map
          ? PodFlowSettings.fromJson(Map<String, dynamic>.from(settingsMap))
          : const PodFlowSettings();
      final feeds = <PodcastFeed>[];
      if (decoded['feeds'] is List) {
        for (final item in decoded['feeds'] as List) {
          if (item is Map) {
            feeds.add(PodcastFeed.fromMap(Map<String, Object?>.from(item)));
          }
        }
      }
      final episodes = <EpisodeItem>[];
      if (decoded['episodes'] is List) {
        for (final item in decoded['episodes'] as List) {
          if (item is Map) {
            episodes.add(EpisodeItem.fromMap(Map<String, Object?>.from(item)));
          }
        }
      }

      final downloadPaths = <String, String>{};
      if (decoded['downloads'] is List) {
        for (final item in decoded['downloads'] as List) {
          if (item is! Map) continue;
          final episodeId = item['episodeId']?.toString();
          final archivePath = item['archivePath']?.toString();
          if (episodeId != null && archivePath != null) {
            downloadPaths[episodeId] = archivePath;
          }
        }
      }
      return UserDataImport(
        settings: settings,
        feeds: feeds,
        episodes: episodes,
        downloadFiles: downloadPaths,
        archive: archive,
      );
    } catch (_) {
      return null;
    }
  }

  Future<Uint8List?> pickAndReadArchive() => pickExportArchive();

  Future<Map<String, String>> restoreDownloads(UserDataImport import) =>
      restoreExportDownloads(import.archive, import.downloadFiles);

  Future<Uint8List> createZip({
    required PodFlowSettings settings,
    required List<PodcastFeed> feeds,
    required List<EpisodeItem> episodes,
  }) async {
    final archive = Archive();
    final downloadManifest = <Map<String, Object?>>[];
    final export = <String, Object?>{
      'app': 'PodFlow',
      'formatVersion': 1,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'settings': settings.toJson(),
      'feeds': feeds.map((feed) => feed.toMap()).toList(),
      'episodes': episodes.map((episode) => episode.toMap()).toList(),
      'downloads': downloadManifest,
    };
    for (final episode in episodes) {
      final downloadPath = episode.downloadPath;
      if (downloadPath == null) continue;
      final bytes = await readExportDownload(downloadPath);
      if (bytes == null) continue;
      final safeName = _safeFileName(
        '${episode.id}_${_fileNameFromPath(downloadPath)}',
      );
      downloadManifest.add({
        'episodeId': episode.id,
        'archivePath': 'podflow/downloads/$safeName',
      });
      archive.addFile(
        ArchiveFile('podflow/downloads/$safeName', bytes.length, bytes),
      );
    }
    final jsonBytes = utf8.encode(
      const JsonEncoder.withIndent('  ').convert(export),
    );
    archive.addFile(
      ArchiveFile('podflow/user-data.json', jsonBytes.length, jsonBytes),
    );

    final encoded = ZipEncoder().encode(archive);
    if (encoded.isEmpty) {
      throw StateError('Die ZIP-Datei konnte nicht erstellt werden.');
    }
    return Uint8List.fromList(encoded);
  }

  Future<String?> save(Uint8List bytes, String fileName) =>
      saveExportArchive(bytes, fileName);

  Future<String?> share(Uint8List bytes, String fileName) =>
      shareExportArchive(bytes, fileName);

  String _safeFileName(String value) {
    final sanitized = value.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return sanitized.isEmpty ? 'download.audio' : sanitized;
  }

  String _fileNameFromPath(String path) {
    final normalized = path.replaceAll('\\', '/');
    final name = normalized.split('/').last;
    return name.isEmpty ? 'download.audio' : name;
  }
}

class UserDataImport {
  final PodFlowSettings settings;
  final List<PodcastFeed> feeds;
  final List<EpisodeItem> episodes;
  final Map<String, String> downloadFiles;
  final Archive archive;

  const UserDataImport({
    required this.settings,
    required this.feeds,
    required this.episodes,
    required this.downloadFiles,
    required this.archive,
  });
}
