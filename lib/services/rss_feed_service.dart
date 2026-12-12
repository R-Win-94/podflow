import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:rss_dart/dart_rss.dart';
import '../models/episode_item.dart';
import '../models/podcast_feed.dart';

class FetchedFeedResult {
  final PodcastFeed feed;
  final List<EpisodeItem> episodes;

  const FetchedFeedResult({
    required this.feed,
    required this.episodes,
  });
}

class RssFeedService {
  final http.Client _client;
  final Duration timeout;

  RssFeedService({
    http.Client? client,
    this.timeout = const Duration(seconds: 15),
  }) : _client = client ?? http.Client();

  Future<FetchedFeedResult> fetchAndParse({
    required String feedUrl,
    String? existingFeedId,
    int? episodeLimit,
  }) async {
    final uri = Uri.tryParse(feedUrl.trim());
    if (uri == null || (!uri.isScheme('http') && !uri.isScheme('https'))) {
      throw const FormatException('Ungültige Feed-URL (http/https erwartet).');
    }

    late final http.Response response;
    try {
      response = await _client
          .get(
            uri,
            headers: const {
              'User-Agent': 'PodFlow/0.1 (+https://local.podflow.app)',
              'Accept':
                  'application/rss+xml, application/atom+xml, application/xml, text/xml;q=0.9, */*;q=0.8',
            },
          )
          .timeout(timeout);
    } on http.ClientException catch (error) {
      if (!kIsWeb) rethrow;
      throw http.ClientException(
        'Der Browser kann diesen Feed nicht abrufen. Der Feed-Server muss '
        'CORS-Anfragen von PodFlow erlauben; prüfe auch deine Verbindung. '
        '${error.message}',
        uri,
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw http.ClientException(
        'Feed-Abruf fehlgeschlagen (HTTP ${response.statusCode}).',
        uri,
      );
    }

    final xmlBody = utf8.decode(response.bodyBytes, allowMalformed: true).trim();
    if (xmlBody.isEmpty) {
      throw const FormatException('Leere Antwort vom Feed-Server.');
    }

    final normalizedUrl = uri.toString();
    final feedId = existingFeedId ?? _stableId('feed', normalizedUrl);
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    if (xmlBody.contains('<feed')) {
      try {
        final atom = AtomFeed.parse(xmlBody);
        final title = (atom.title ?? '').trim().isNotEmpty
            ? atom.title!.trim()
            : uri.host;
        final feedArtwork = _cleanUrl(atom.icon ?? atom.logo);
        final feedDescription = _stripHtml(atom.subtitle ?? '');
        final items = atom.items;
        final episodes = <EpisodeItem>[];

        for (var i = 0; i < items.length; i++) {
          final item = items[i];
          final epTitle = (item.title ?? '').trim();
          if (epTitle.isEmpty) continue;

          final publishedAt = _parseDateTime(item.updated ?? item.published);
          final audioUrl = _extractAtomAudioUrl(item);
          final summary = _stripHtml(item.summary ?? item.content ?? '');
          final stableKey = _firstNonEmpty([
            item.id,
            audioUrl,
            item.links.firstOrNull?.href,
            _normalizeTitle(epTitle),
          ]);
          final epId = _stableId('ep', '$feedId|$stableKey');

          episodes.add(
            EpisodeItem(
              id: epId,
              feedId: feedId,
              podcastName: title,
              title: epTitle,
              durationLabel: '',
              releaseCycleHint: 'unregelmäßig',
              bucket: EpisodeBucket.newEpisodes,
              isFavorite: false,
              audioUrl: audioUrl,
              publishedAtEpochMs: publishedAt?.millisecondsSinceEpoch ?? 0,
              artworkUrl: feedArtwork,
              summary: summary,
              durationSeconds: 0,
            ),
          );
        }

        final cycleHint = _estimateReleaseCycleHint(episodes);
        final stampedEpisodes = episodes
            .map((e) => e.copyWith(releaseCycleHint: cycleHint))
            .toList();

        final feed = PodcastFeed(
          id: feedId,
          title: title,
          feedUrl: normalizedUrl,
          releaseCycleHint: cycleHint,
          episodeLimit: episodeLimit,
          updatedAtEpochMs: nowMs,
          artworkUrl: feedArtwork,
          description: feedDescription,
        );

        return FetchedFeedResult(feed: feed, episodes: stampedEpisodes);
      } catch (_) {
        // Fallback auf RssFeed.parse
      }
    }

    final rss = RssFeed.parse(xmlBody);
    final channelTitle = (rss.title ?? '').trim().isNotEmpty
        ? rss.title!.trim()
        : uri.host;
    final feedArtwork = _cleanUrl(
      rss.itunes?.image?.href ?? rss.image?.url,
    );
    final feedDescription = _stripHtml(
      rss.description ?? rss.itunes?.summary ?? '',
    );
    final items = rss.items;
    final episodes = <EpisodeItem>[];

    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      final epTitle = (item.title ?? '').trim();
      if (epTitle.isEmpty) continue;

      final publishedAt = _parseDateTime(item.pubDate);
      final audioUrl = _cleanUrl(item.enclosure?.url);
      final duration = item.itunes?.duration;
      final durationSeconds =
          (duration != null && duration.inSeconds > 0) ? duration.inSeconds : 0;
      final durationLabel = _formatDuration(duration);
      final epArtwork = _cleanUrl(item.itunes?.image?.href) ?? feedArtwork;
      final summary = _stripHtml(
        item.content?.value ?? item.description ?? item.itunes?.summary ?? '',
      );
      final stableKey = _firstNonEmpty([
        item.guid,
        audioUrl,
        item.link,
        _normalizeTitle(epTitle),
      ]);
      final epId = _stableId('ep', '$feedId|$stableKey');

      episodes.add(
        EpisodeItem(
          id: epId,
          feedId: feedId,
          podcastName: channelTitle,
          title: epTitle,
          durationLabel: durationLabel,
          releaseCycleHint: 'unregelmäßig',
          bucket: EpisodeBucket.newEpisodes,
          isFavorite: false,
          audioUrl: audioUrl,
          publishedAtEpochMs: publishedAt?.millisecondsSinceEpoch ?? 0,
          artworkUrl: epArtwork,
          summary: summary,
          durationSeconds: durationSeconds,
        ),
      );
    }

    final cycleHint = _estimateReleaseCycleHint(episodes);
    final stampedEpisodes = episodes
        .map((e) => e.copyWith(releaseCycleHint: cycleHint))
        .toList();

    final feed = PodcastFeed(
      id: feedId,
      title: channelTitle,
      feedUrl: normalizedUrl,
      releaseCycleHint: cycleHint,
      episodeLimit: episodeLimit,
      updatedAtEpochMs: nowMs,
      artworkUrl: feedArtwork,
      description: feedDescription,
    );

    return FetchedFeedResult(feed: feed, episodes: stampedEpisodes);
  }

  String _firstNonEmpty(List<String?> candidates) {
    for (final raw in candidates) {
      final trimmed = raw?.trim() ?? '';
      if (trimmed.isNotEmpty) return trimmed;
    }
    return '';
  }

  String _normalizeTitle(String raw) {
    return raw
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'")
        .replaceAll('–', '-')
        .replaceAll('—', '-')
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), ' ');
  }

  String? _cleanUrl(String? raw) {
    final trimmed = raw?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  String _stripHtml(String raw) {
    if (raw.isEmpty) return '';
    return raw
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</p\s*>', caseSensitive: false), '\n\n')
        .replaceAll(RegExp(r'<[^>]+>'), '')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&nbsp;', ' ')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }

  String? _extractAtomAudioUrl(AtomItem item) {
    final links = item.links;
    if (links.isEmpty) return null;
    for (final link in links) {
      final href = link.href?.trim();
      final type = (link.type ?? '').toLowerCase();
      final rel = (link.rel ?? '').toLowerCase();
      if (href != null &&
          href.isNotEmpty &&
          (type.startsWith('audio/') || rel == 'enclosure')) {
        return href;
      }
    }
    return _cleanUrl(links.first.href);
  }

  DateTime? _parseDateTime(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final trimmed = raw.trim();
    final iso = DateTime.tryParse(trimmed);
    if (iso != null) return iso.toUtc();

    final withoutDay = trimmed.replaceFirst(
      RegExp(r'^[A-Za-z]{2,9},\s*'),
      '',
    );
    final parts = withoutDay.split(RegExp(r'\s+'));
    if (parts.length < 4) return null;

    final day = int.tryParse(parts[0]);
    final month = _monthFromName(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null) return null;

    final timeParts = parts[3].split(':');
    final hour = timeParts.isNotEmpty ? int.tryParse(timeParts[0]) ?? 0 : 0;
    final minute = timeParts.length > 1 ? int.tryParse(timeParts[1]) ?? 0 : 0;
    final second = timeParts.length > 2 ? int.tryParse(timeParts[2]) ?? 0 : 0;

    var utcDate = DateTime.utc(year, month, day, hour, minute, second);

    if (parts.length >= 5) {
      final tz = parts[4].trim();
      final offsetMatch = RegExp(r'^([+-])(\d{2}):?(\d{2})$').firstMatch(tz);
      if (offsetMatch != null) {
        final sign = offsetMatch.group(1) == '-' ? -1 : 1;
        final offHours = int.tryParse(offsetMatch.group(2) ?? '0') ?? 0;
        final offMinutes = int.tryParse(offsetMatch.group(3) ?? '0') ?? 0;
        final totalOffset = Duration(
          hours: sign * offHours,
          minutes: sign * offMinutes,
        );
        utcDate = utcDate.subtract(totalOffset);
      } else if (tz.toUpperCase() == 'CET') {
        utcDate = utcDate.subtract(const Duration(hours: 1));
      } else if (tz.toUpperCase() == 'CEST') {
        utcDate = utcDate.subtract(const Duration(hours: 2));
      }
    }

    return utcDate;
  }

  int? _monthFromName(String name) {
    switch (name.toLowerCase()) {
      case 'jan':
        return 1;
      case 'feb':
        return 2;
      case 'mar':
        return 3;
      case 'apr':
        return 4;
      case 'may':
        return 5;
      case 'jun':
        return 6;
      case 'jul':
        return 7;
      case 'aug':
        return 8;
      case 'sep':
        return 9;
      case 'oct':
        return 10;
      case 'nov':
        return 11;
      case 'dec':
        return 12;
      default:
        return null;
    }
  }

  String _formatDuration(Duration? duration) {
    if (duration == null || duration.inSeconds <= 0) return '';
    final minutes = duration.inMinutes;
    if (minutes < 1) return '${duration.inSeconds} Sek.';
    return '$minutes Min.';
  }

  String _estimateReleaseCycleHint(List<EpisodeItem> episodes) {
    if (episodes.length < 2) return 'unregelmäßig';
    final sorted = [...episodes]
      ..sort((a, b) => b.publishedAtEpochMs.compareTo(a.publishedAtEpochMs));

    final sampleCount = sorted.length < 10 ? sorted.length : 10;
    final diffsInDays = <double>[];
    for (var i = 0; i < sampleCount - 1; i++) {
      final diffMs =
          (sorted[i].publishedAtEpochMs - sorted[i + 1].publishedAtEpochMs)
              .abs();
      if (diffMs > 0) {
        diffsInDays.add(diffMs / Duration.millisecondsPerDay);
      }
    }
    if (diffsInDays.isEmpty) return 'unregelmäßig';

    diffsInDays.sort();
    final mid = diffsInDays.length ~/ 2;
    final typicalDays = diffsInDays.length.isOdd
        ? diffsInDays[mid]
        : (diffsInDays[mid - 1] + diffsInDays[mid]) / 2.0;

    if (typicalDays <= 1.6) return 'täglich';
    if (typicalDays <= 3.5) return 'mehrmals pro Woche';
    if (typicalDays <= 9.5) return 'meist wöchentlich';
    if (typicalDays <= 18.0) return 'etwa alle 2 Wochen';
    if (typicalDays <= 40.0) return 'etwa monatlich';
    return 'unregelmäßig';
  }

  String _stableId(String prefix, String input) {
    var hash = 0x811c9dc5;
    final bytes = utf8.encode(input);
    for (final b in bytes) {
      hash ^= b;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return '$prefix-${hash.toRadixString(16).padLeft(8, '0')}';
  }

  void dispose() {
    _client.close();
  }
}