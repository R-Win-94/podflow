import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../models/episode_item.dart';
import '../models/podcast_feed.dart';

class PodFlowDatabase {
  static const String dbFileName = 'podflow.db';
  static const int dbVersion = 4;

  final String? _databasePath;

  Database? _db;

  PodFlowDatabase({String? databasePath}) : _databasePath = databasePath;

  Future<void> ensureInitialized() async {
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.windows ||
            defaultTargetPlatform == TargetPlatform.linux ||
            defaultTargetPlatform == TargetPlatform.macOS)) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    if (!kIsWeb && _databasePath == null) {
      final supportDir = await getApplicationSupportDirectory();
      final dbDir = p.join(supportDir.path, 'databases');
      await databaseFactory.setDatabasesPath(dbDir);
    }
  }

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    await ensureInitialized();

    final dbPath = _databasePath ??
        (kIsWeb
            ? dbFileName
            : p.join(await databaseFactory.getDatabasesPath(), dbFileName));
    debugPrint('[PodFlowDB] Opening database at: $dbPath');

    _db = await openDatabase(
      dbPath,
      version: dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON;');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE feeds (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            feed_url TEXT NOT NULL,
            release_cycle_hint TEXT NOT NULL DEFAULT 'unregelmäßig',
            episode_limit INTEGER,
            updated_at_ms INTEGER NOT NULL DEFAULT 0,
            artwork_url TEXT,
            description TEXT NOT NULL DEFAULT '',
            is_surprise INTEGER NOT NULL DEFAULT 0
          );
        ''');

        await db.execute('''
          CREATE TABLE episodes (
            id TEXT PRIMARY KEY,
            feed_id TEXT NOT NULL,
            podcast_name TEXT NOT NULL,
            title TEXT NOT NULL,
            duration_label TEXT NOT NULL DEFAULT '',
            release_cycle_hint TEXT NOT NULL DEFAULT 'unregelmäßig',
            bucket TEXT NOT NULL DEFAULT 'newEpisodes',
            is_favorite INTEGER NOT NULL DEFAULT 0,
            audio_url TEXT,
            published_at_ms INTEGER NOT NULL DEFAULT 0,
            artwork_url TEXT,
            summary TEXT NOT NULL DEFAULT '',
            position_seconds INTEGER NOT NULL DEFAULT 0,
            duration_seconds INTEGER NOT NULL DEFAULT 0,
            is_completed INTEGER NOT NULL DEFAULT 0,
            download_path TEXT,
            FOREIGN KEY (feed_id) REFERENCES feeds (id) ON DELETE CASCADE
          );
        ''');

        await db.execute(
          'CREATE INDEX idx_episodes_podcast_bucket ON episodes (podcast_name, bucket, published_at_ms DESC);',
        );
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE feeds ADD COLUMN artwork_url TEXT;');
          await db.execute(
            "ALTER TABLE feeds ADD COLUMN description TEXT NOT NULL DEFAULT '';",
          );
          await db.execute('ALTER TABLE episodes ADD COLUMN artwork_url TEXT;');
          await db.execute(
            "ALTER TABLE episodes ADD COLUMN summary TEXT NOT NULL DEFAULT '';",
          );
          await db.execute(
            'ALTER TABLE episodes ADD COLUMN position_seconds INTEGER NOT NULL DEFAULT 0;',
          );
          await db.execute(
            'ALTER TABLE episodes ADD COLUMN duration_seconds INTEGER NOT NULL DEFAULT 0;',
          );
          await db.execute(
            'ALTER TABLE episodes ADD COLUMN is_completed INTEGER NOT NULL DEFAULT 0;',
          );
        }
        if (oldVersion < 3) {
          await db
              .execute('ALTER TABLE episodes ADD COLUMN download_path TEXT;');
        }
        if (oldVersion < 4) {
          await db.execute(
            'ALTER TABLE feeds ADD COLUMN is_surprise INTEGER NOT NULL DEFAULT 0;',
          );
        }
      },
    );

    return _db!;
  }

  int _asInt(Object? value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value == null) return fallback;
    return int.tryParse(value.toString()) ?? fallback;
  }

  String _normalizeTitle(String? input) {
    final decoded = (input ?? '')
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('–', '-')
        .replaceAll('—', '-')
        .trim()
        .toLowerCase();
    return decoded.replaceAll(RegExp(r'\s+'), ' ');
  }

  Future<int> _queryCount(Database db, String table) async {
    final allowedTable = table == 'feeds' ? 'feeds' : 'episodes';
    final rows =
        await db.rawQuery('SELECT COUNT(*) AS cnt FROM $allowedTable;');
    if (rows.isEmpty) return 0;
    return _asInt(rows.first['cnt']);
  }

  Future<List<PodcastFeed>> getAllFeeds() async {
    final db = await database;
    final rows = await db.query('feeds', orderBy: 'title COLLATE NOCASE ASC');
    return rows.map(PodcastFeed.fromMap).toList();
  }

  Future<void> upsertFeed(PodcastFeed feed) async {
    final db = await database;
    final values = feed.toMap();
    await db.transaction((txn) async {
      await txn.insert(
        'feeds',
        values,
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
      await txn.update(
        'feeds',
        values,
        where: 'id = ?',
        whereArgs: [feed.id],
      );
    });
  }

  Future<void> deleteFeed(String feedId) async {
    final db = await database;
    await db.delete('feeds', where: 'id = ?', whereArgs: [feedId]);
  }

  Future<void> clearAllUserData() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('episodes');
      await txn.delete('feeds');
    });
    await db.execute('VACUUM;');
  }

  Future<void> updateFeedEpisodeLimit(String podcastName, int? limit) async {
    final db = await database;
    await db.update(
      'feeds',
      {'episode_limit': limit},
      where: 'title = ?',
      whereArgs: [podcastName],
    );
  }

  Future<List<EpisodeItem>> getAllEpisodes() async {
    final db = await database;
    final rows = await db.query(
      'episodes',
      orderBy: 'published_at_ms DESC, rowid DESC',
    );
    final items = rows.map(EpisodeItem.fromMap).toList();
    final favCount = items.where((e) => e.isFavorite).length;
    final completedCount = items.where((e) => e.isCompleted).length;
    debugPrint(
      '[PodFlowDB] getAllEpisodes: total=${items.length}, fav=$favCount, completed=$completedCount',
    );
    return items;
  }

  Future<void> upsertEpisode(EpisodeItem episode) async {
    final db = await database;
    await db.insert(
      'episodes',
      episode.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> upsertEpisodes(List<EpisodeItem> episodes) async {
    if (episodes.isEmpty) return;
    final db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final ep in episodes) {
        batch.insert(
          'episodes',
          ep.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  /// Identifiziert bestehende Folgen anhand des normalisierten Titels
  /// und aktualisiert nur Feed-Metadaten, ohne Nutzerdaten zu überschreiben.
  Future<void> upsertEpisodesPreservingUserState(
    List<EpisodeItem> incoming, {
    bool matchAcrossFeeds = true,
  }) async {
    if (incoming.isEmpty) return;
    final db = await database;

    final existingRows = await db.query(
      'episodes',
      columns: ['id', 'feed_id', 'podcast_name', 'title'],
    );

    final feedTitleToId = <String, String>{};
    final podcastTitleToId = <String, String>{};
    final anyTitleToId = <String, String>{};

    for (final row in existingRows) {
      final rowId = (row['id'] as String?) ?? '';
      if (rowId.isEmpty) continue;
      final normTitle = _normalizeTitle(row['title'] as String?);
      if (normTitle.isEmpty) continue;

      final feedId = (row['feed_id'] as String?)?.trim() ?? '';
      final normPod = _normalizeTitle(row['podcast_name'] as String?);

      if (feedId.isNotEmpty) {
        feedTitleToId.putIfAbsent('$feedId|$normTitle', () => rowId);
      }
      if (normPod.isNotEmpty) {
        podcastTitleToId.putIfAbsent('$normPod|$normTitle', () => rowId);
      }
      anyTitleToId.putIfAbsent(normTitle, () => rowId);
    }

    var matchedCount = 0;
    var insertedCount = 0;

    await db.transaction((txn) async {
      final batch = txn.batch();

      for (final ep in incoming) {
        final normTitle = _normalizeTitle(ep.title);
        if (normTitle.isEmpty) continue;

        final feedTrim = ep.feedId.trim();
        final normPod = _normalizeTitle(ep.podcastName);

        final matchedId = (feedTrim.isNotEmpty
                ? feedTitleToId['$feedTrim|$normTitle']
                : null) ??
            (matchAcrossFeeds
                ? ((normPod.isNotEmpty
                        ? podcastTitleToId['$normPod|$normTitle']
                        : null) ??
                    anyTitleToId[normTitle])
                : null);

        if (matchedId == null) {
          insertedCount++;
          batch.insert(
            'episodes',
            ep.toMap(),
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
          if (feedTrim.isNotEmpty) {
            feedTitleToId.putIfAbsent('$feedTrim|$normTitle', () => ep.id);
          }
          if (normPod.isNotEmpty) {
            podcastTitleToId.putIfAbsent('$normPod|$normTitle', () => ep.id);
          }
          anyTitleToId.putIfAbsent(normTitle, () => ep.id);
          continue;
        }

        matchedCount++;
        final cleanAudio = (ep.audioUrl ?? '').trim();
        final updates = <String, Object?>{
          'feed_id': ep.feedId,
          'podcast_name': ep.podcastName,
          'title': ep.title,
          'duration_label': ep.durationLabel,
          'release_cycle_hint': ep.releaseCycleHint,
          'published_at_ms': ep.publishedAtEpochMs,
          'artwork_url': ep.artworkUrl,
          'summary': ep.summary,
        };
        if (cleanAudio.isNotEmpty) {
          updates['audio_url'] = cleanAudio;
        }

        batch.update(
          'episodes',
          updates,
          where: 'id = ?',
          whereArgs: [matchedId],
        );
      }

      await batch.commit(noResult: true);
    });

    debugPrint(
      '[PodFlowDB] upsertEpisodesPreservingUserState: incoming=${incoming.length}, matched=$matchedCount, inserted=$insertedCount',
    );
  }

  Future<void> updateEpisodeFavorite({
    required String episodeId,
    required bool isFavorite,
    required EpisodeBucket bucket,
  }) async {
    final db = await database;
    final updated = await db.update(
      'episodes',
      {
        'is_favorite': isFavorite ? 1 : 0,
        'bucket': bucket.name,
      },
      where: 'id = ?',
      whereArgs: [episodeId],
    );
    debugPrint(
      '[PodFlowDB] updateEpisodeFavorite: id=$episodeId, isFavorite=$isFavorite, bucket=${bucket.name}, rowsUpdated=$updated',
    );
  }

  Future<void> updateEpisodeBucket({
    required String episodeId,
    required EpisodeBucket bucket,
  }) async {
    final db = await database;
    final updated = await db.update(
      'episodes',
      {'bucket': bucket.name},
      where: 'id = ?',
      whereArgs: [episodeId],
    );
    debugPrint(
      '[PodFlowDB] updateEpisodeBucket: id=$episodeId, bucket=${bucket.name}, rowsUpdated=$updated',
    );
  }

  Future<void> updateEpisodeProgress({
    required String episodeId,
    required int positionSeconds,
    required int durationSeconds,
    required bool isCompleted,
  }) async {
    final db = await database;
    final updated = await db.update(
      'episodes',
      {
        'position_seconds': positionSeconds,
        'duration_seconds': durationSeconds,
        'is_completed': isCompleted ? 1 : 0,
      },
      where: 'id = ?',
      whereArgs: [episodeId],
    );
    debugPrint(
      '[PodFlowDB] updateEpisodeProgress: id=$episodeId, pos=$positionSeconds, dur=$durationSeconds, completed=$isCompleted, rowsUpdated=$updated',
    );
  }

  Future<void> updateEpisodeDownloadPath({
    required String episodeId,
    required String? downloadPath,
  }) async {
    final db = await database;
    await db.update(
      'episodes',
      {'download_path': downloadPath},
      where: 'id = ?',
      whereArgs: [episodeId],
    );
  }

  Future<void> deleteEpisode(String episodeId) async {
    final db = await database;
    await db.delete('episodes', where: 'id = ?', whereArgs: [episodeId]);
  }

  Future<void> seedSampleDataIfEmpty({
    required List<PodcastFeed> feeds,
    required List<EpisodeItem> episodes,
  }) async {
    final db = await database;
    final existingFeeds = await _queryCount(db, 'feeds');
    final existingEpisodes = await _queryCount(db, 'episodes');

    if (existingFeeds == 0 && feeds.isNotEmpty) {
      await db.transaction((txn) async {
        final batch = txn.batch();
        for (final feed in feeds) {
          batch.insert(
            'feeds',
            feed.toMap(),
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
        }
        await batch.commit(noResult: true);
      });
    }

    if (existingEpisodes == 0 && episodes.isNotEmpty) {
      await upsertEpisodes(episodes);
    }
  }

  Future<void> close() async {
    final db = _db;
    _db = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }
}
