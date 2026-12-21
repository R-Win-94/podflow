import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/country_catalog.dart';

class PodcastSearchResult {
  final String title;
  final String author;
  final String feedUrl;
  final String releaseCycleHint;
  final String? artworkUrl;

  const PodcastSearchResult({
    required this.title,
    required this.author,
    required this.feedUrl,
    required this.releaseCycleHint,
    this.artworkUrl,
  });
}

class PodcastSearchService {
  final http.Client _client;
  final Duration timeout;

  PodcastSearchService({
    http.Client? client,
    this.timeout = const Duration(seconds: 12),
  }) : _client = client ?? http.Client();

  Future<List<PodcastSearchResult>> search(
    String query, {
    String countryCode = 'DE',
    int limit = 20,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];

    final normalizedCountry = _normalizeCountry(countryCode);
    final uri = Uri.https(
      'itunes.apple.com',
      '/search',
      {
        'term': trimmed,
        'media': 'podcast',
        'entity': 'podcast',
        'country': normalizedCountry,
        'limit': limit.toString(),
      },
    );

    final response = await _client.get(
      uri,
      headers: const {
        'User-Agent': 'PodFlow/0.1 (+https://local.podflow.app)',
        'Accept': 'application/json',
      },
    ).timeout(timeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw http.ClientException(
        'Podcast-Suche fehlgeschlagen (HTTP \${response.statusCode}).',
        uri,
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) return const [];

    final rawResults = decoded['results'];
    if (rawResults is! List) return const [];

    final results = <PodcastSearchResult>[];
    for (final item in rawResults) {
      if (item is! Map<String, dynamic>) continue;
      final feedUrl = (item['feedUrl'] as String?)?.trim() ?? '';
      final title = (item['collectionName'] as String?)?.trim() ??
          (item['trackName'] as String?)?.trim() ??
          '';
      if (feedUrl.isEmpty || title.isEmpty) continue;

      final author = (item['artistName'] as String?)?.trim() ?? '';
      final artwork = (item['artworkUrl100'] as String?)?.trim() ??
          (item['artworkUrl60'] as String?)?.trim();
      final releaseDateRaw = (item['releaseDate'] as String?)?.trim();
      final releaseCycleHint = _estimateHintFromLatestDate(releaseDateRaw);

      results.add(
        PodcastSearchResult(
          title: title,
          author: author,
          feedUrl: feedUrl,
          releaseCycleHint: releaseCycleHint,
          artworkUrl: (artwork != null && artwork.isNotEmpty) ? artwork : null,
        ),
      );
    }

    return results;
  }

  Future<List<PodcastSearchResult>> topPodcastsByCountry(
    String countryCode, {
    int limit = 100,
  }) async {
    final country = _normalizeCountry(countryCode);
    final uri = Uri.https(
      'itunes.apple.com',
      '/$country/rss/toppodcasts/limit=$limit/json',
    );
    final response = await _client.get(uri).timeout(timeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw http.ClientException(
        'Podcaster-Charts konnten nicht geladen werden (HTTP ${response.statusCode}).',
        uri,
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) return const [];
    final feed = decoded['feed'];
    if (feed is! Map<String, dynamic>) return const [];
    final entries = feed['entry'];
    if (entries is! List) return const [];

    final ids = <String>[];
    for (final entry in entries) {
      if (entry is! Map) continue;
      final id = entry['id'];
      if (id is! Map) continue;
      final attributes = id['attributes'];
      if (attributes is! Map) continue;
      final value = attributes['im:id']?.toString().trim();
      if (value != null && value.isNotEmpty) ids.add(value);
    }
    if (ids.isEmpty) return const [];
    return _lookupPodcasts(ids, country);
  }

  Future<List<PodcastSearchResult>> topPodcastsByLanguages(
    List<String> languages, {
    int limit = 100,
  }) async {
    final codes = chartCountryCodesForLanguages(languages);
    if (codes.isEmpty) return const [];
    final combined = <String, PodcastSearchResult>{};
    for (final code in codes) {
      final results = await topPodcastsByCountry(code, limit: 100);
      for (final result in results) {
        final key = result.feedUrl.trim().toLowerCase();
        if (key.isNotEmpty) combined.putIfAbsent(key, () => result);
        if (combined.length >= limit) break;
      }
      if (combined.length >= limit) break;
    }
    return combined.values.take(limit).toList();
  }

  Future<List<PodcastSearchResult>> _lookupPodcasts(
    List<String> ids,
    String country,
  ) async {
    final uri = Uri.https(
      'itunes.apple.com',
      '/lookup',
      {
        'id': ids.join(','),
        'country': country,
        'entity': 'podcast',
        'limit': ids.length.toString(),
      },
    );
    final response = await _client.get(uri).timeout(timeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw http.ClientException(
        'Podcaster-Charts konnten nicht aufgelost werden (HTTP ${response.statusCode}).',
        uri,
      );
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) return const [];
    final rawResults = decoded['results'];
    if (rawResults is! List) return const [];

    final results = <PodcastSearchResult>[];
    for (final item in rawResults) {
      if (item is! Map<String, dynamic>) continue;
      final feedUrl = (item['feedUrl'] as String?)?.trim() ?? '';
      final title = (item['collectionName'] as String?)?.trim() ?? '';
      if (feedUrl.isEmpty || title.isEmpty) continue;
      final author = (item['artistName'] as String?)?.trim() ?? '';
      final artwork = (item['artworkUrl100'] as String?)?.trim() ??
          (item['artworkUrl60'] as String?)?.trim();
      results.add(
        PodcastSearchResult(
          title: title,
          author: author,
          feedUrl: feedUrl,
          releaseCycleHint: 'Top-100-Podcast',
          artworkUrl: artwork != null && artwork.isNotEmpty ? artwork : null,
        ),
      );
    }
    return results;
  }

  String _normalizeCountry(String regionCode) {
    final upper = regionCode.trim().toUpperCase();
    if (upper == 'SN' || upper == 'SACHSEN') return 'DE';
    if (upper == 'THE UK' || upper == 'UK') return 'GB';
    if (upper.length == 2) return upper;
    return 'DE';
  }

  String _estimateHintFromLatestDate(String? isoDate) {
    if (isoDate == null || isoDate.isEmpty) return 'unregelmäßig';
    final parsed = DateTime.tryParse(isoDate);
    if (parsed == null) return 'unregelmäßig';
    final ageDays = DateTime.now().toUtc().difference(parsed.toUtc()).inDays;
    if (ageDays <= 7) return 'meist wöchentlich';
    if (ageDays <= 16) return 'etwa alle 2 Wochen';
    if (ageDays <= 35) return 'etwa monatlich';
    return 'unregelmäßig';
  }

  void dispose() {
    _client.close();
  }
}
