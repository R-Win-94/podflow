import 'package:flutter/services.dart' show rootBundle;
import '../models/app_settings.dart';

class PodFlowStrings {
  final String language;
  final bool saxonDialect;
  final FormalityStyle formality;
  final String delimiter;
  final List<String> availableLanguages;
  final Map<String, Map<String, String>> _entriesByGermanKey;

  const PodFlowStrings({
    required this.language,
    this.saxonDialect = false,
    required this.formality,
    this.delimiter = '|',
    this.availableLanguages = const ['Deutsch'],
    Map<String, Map<String, String>> entriesByGermanKey = const {},
  }) : _entriesByGermanKey = entriesByGermanKey;

  bool get isSie => formality == FormalityStyle.formalSie;

  static Future<PodFlowStrings> load({
    required String language,
    required FormalityStyle formality,
    bool saxonDialect = false,
    String assetPath = 'assets/l10n/translations.csv',
    String? delimiter,
  }) async {
    try {
      final raw = await rootBundle.loadString(assetPath);
      return PodFlowStrings.fromCsv(
        raw,
        language: language,
        formality: formality,
        saxonDialect: saxonDialect,
        delimiter: delimiter,
      );
    } catch (_) {
      return PodFlowStrings(
        language: language,
        formality: formality,
        saxonDialect: saxonDialect,
        delimiter: delimiter ?? '|',
      );
    }
  }

  factory PodFlowStrings.fromCsv(
    String csvContent, {
    required String language,
    required FormalityStyle formality,
    bool saxonDialect = false,
    String? delimiter,
  }) {
    final activeDelimiter = delimiter ?? _detectDelimiter(csvContent);
    final rows = _parseRows(csvContent, activeDelimiter);
    if (rows.isEmpty) {
      return PodFlowStrings(
        language: language,
        formality: formality,
        saxonDialect: saxonDialect,
        delimiter: activeDelimiter,
      );
    }

    final headers = rows.first.map((h) => h.trim()).toList();
    if (headers.isEmpty) {
      return PodFlowStrings(
        language: language,
        formality: formality,
        saxonDialect: saxonDialect,
        delimiter: activeDelimiter,
      );
    }

    final languages = <String>[];
    for (final header in headers) {
      if (header.isNotEmpty &&
          header != 'Säggssch' &&
          !languages.contains(header)) {
        languages.add(header);
      }
    }
    if (!languages.contains('Deutsch')) {
      languages.insert(0, 'Deutsch');
    }

    final table = <String, Map<String, String>>{};
    for (var r = 1; r < rows.length; r++) {
      final row = rows[r];
      if (row.isEmpty) continue;
      final germanKey = row[0].trim();
      if (germanKey.isEmpty) continue;

      final byLang = <String, String>{};
      for (var c = 0; c < headers.length && c < row.length; c++) {
        final colName = headers[c].trim();
        if (colName.isEmpty) continue;
        byLang[colName] = row[c].trim();
      }
      byLang.putIfAbsent('Deutsch', () => germanKey);
      table[germanKey] = byLang;
    }

    return PodFlowStrings(
      language: language,
      formality: formality,
      saxonDialect: saxonDialect,
      delimiter: activeDelimiter,
      availableLanguages: languages,
      entriesByGermanKey: table,
    );
  }

  PodFlowStrings withConfig({
    required String language,
    required FormalityStyle formality,
    bool saxonDialect = false,
  }) {
    return PodFlowStrings(
      language: language,
      formality: formality,
      saxonDialect: saxonDialect,
      delimiter: delimiter,
      availableLanguages: availableLanguages,
      entriesByGermanKey: _entriesByGermanKey,
    );
  }

  String tr(String germanKey, {Map<String, String> params = const {}}) {
    final row = _entriesByGermanKey[germanKey];
    var text = germanKey;

    if (row != null) {
      final chosen = saxonDialect && language == 'Deutsch'
          ? row['Säggssch']
          : row[language];
      if (chosen != null && chosen.isNotEmpty) {
        text = chosen;
      } else {
        final fallbackGerman = row['Deutsch'];
        if (fallbackGerman != null && fallbackGerman.isNotEmpty) {
          text = fallbackGerman;
        }
      }
    }

    for (final entry in params.entries) {
      text = text.replaceAll('{${entry.key}}', entry.value);
    }
    return text;
  }

  static String _detectDelimiter(String content) {
    final normalized = content.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final firstLine = normalized.split('\n').firstWhere(
          (line) => line.trim().isNotEmpty,
          orElse: () => '',
        );
    if (firstLine.contains('|')) return '|';
    if (firstLine.contains(';')) return ';';
    return ',';
  }

  static List<List<String>> _parseRows(String input, String delimiter) {
    final normalized = input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final rows = <List<String>>[];
    var currentRow = <String>[];
    var currentField = StringBuffer();
    var inQuotes = false;

    for (var i = 0; i < normalized.length; i++) {
      final ch = normalized[i];
      if (inQuotes) {
        if (ch == '"') {
          final nextIsQuote =
              i + 1 < normalized.length && normalized[i + 1] == '"';
          if (nextIsQuote) {
            currentField.write('"');
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          currentField.write(ch);
        }
      } else {
        if (ch == '"') {
          inQuotes = true;
        } else if (ch == delimiter) {
          currentRow.add(currentField.toString());
          currentField = StringBuffer();
        } else if (ch == '\n') {
          currentRow.add(currentField.toString());
          currentField = StringBuffer();
          final hasContent = currentRow.any((cell) => cell.trim().isNotEmpty);
          if (hasContent) {
            rows.add(currentRow);
          }
          currentRow = <String>[];
        } else {
          currentField.write(ch);
        }
      }
    }

    if (currentField.isNotEmpty || currentRow.isNotEmpty) {
      currentRow.add(currentField.toString());
      final hasContent = currentRow.any((cell) => cell.trim().isNotEmpty);
      if (hasContent) {
        rows.add(currentRow);
      }
    }

    return rows;
  }

  String languageDisplayName(String language) {
    switch (language) {
      case 'English(UK)':
        return 'English (UK)';
      case 'Francais':
        return 'Français';
      default:
        return language;
    }
  }

  String episodeLimitLabel(int? limit) {
    if (limit == null) return tr('Kein Limit');
    if (limit == 1) return tr('1 Folge');
    return tr('{count} Folgen', params: {'count': '$limit'});
  }

  String episodeCountLabel(int count) {
    if (count == 1) return tr('1 Folge');
    return tr('{count} Folgen', params: {'count': '$count'});
  }

  String totalEpisodesLabel(int count) {
    if (count == 1) return tr('1 Episode gesamt');
    return tr('{count} Episoden gesamt', params: {'count': '$count'});
  }

  String sleepTimerOption(int minutes) =>
      tr('{count} Minuten', params: {'count': '$minutes'});

  String releaseCycleHint(String hint) => tr(hint);

  String relativeDate(int publishedAtEpochMs, {DateTime? now}) {
    if (publishedAtEpochMs <= 0) return tr('Unbekanntes Datum');

    final published =
        DateTime.fromMillisecondsSinceEpoch(publishedAtEpochMs).toLocal();
    final difference = (now ?? DateTime.now()).difference(published);

    if (difference.isNegative) {
      final minutes = difference.inMinutes.abs();
      if (minutes <= 1) return tr('Gerade eben');
      if (difference.inHours.abs() < 1) {
        return tr('In {count} Minuten', params: {'count': '$minutes'});
      }
      if (difference.inDays.abs() < 1) {
        if (difference.inHours.abs() == 1) return tr('In einer Stunde');
        return tr(
          'In {count} Stunden',
          params: {'count': '${difference.inHours.abs()}'},
        );
      }
      if (difference.inDays.abs() == 1) return tr('Morgen');
      return tr(
        'In {count} Tagen',
        params: {'count': '${difference.inDays.abs()}'},
      );
    }
    if (difference.inHours < 1) {
      final minutes = difference.inMinutes;
      if (minutes <= 1) return tr('Gerade eben');
      return tr('Vor {count} Minuten', params: {'count': '$minutes'});
    }
    if (difference.inHours < 24) {
      return tr(
        'Vor {count} Stunden',
        params: {'count': '${difference.inHours}'},
      );
    }

    final days = difference.inDays;
    if (days == 1) return tr('Gestern');
    if (days < 7) {
      return tr('Vor {count} Tagen', params: {'count': '$days'});
    }
    if (days < 30) {
      final weeks = (days / 7).floor();
      return weeks == 1
          ? tr('Vor einer Woche')
          : tr('Vor {count} Wochen', params: {'count': '$weeks'});
    }
    if (days < 365) {
      final months = (days / 30).floor();
      return months == 1
          ? tr('Vor einem Monat')
          : tr('Vor {count} Monaten', params: {'count': '$months'});
    }

    final years = (days / 365).floor();
    return years == 1
        ? tr('Vor einem Jahr')
        : tr('Vor {count} Jahren', params: {'count': '$years'});
  }

  String get appTitle => 'PodFlow';
  String get settings => tr('Einstellungen');
  String get subscriptions => tr('Abos');
  String get languageLabel => tr('Sprache');
  String get formalityLabel => tr('Anrede');
  String get regionLabel => tr('Region');
  String get personalDuLabel => tr('Persönlich (Du)');
  String get formalSieLabel => tr('Förmlich (Sie)');
  String get accentColorLabel => tr('Akzentfarbe');

  String get welcomeBanner => tr(
        isSie
            ? 'Willkommen bei PodFlow – Ihrem ruhigen, privaten Podcast-Bereich.'
            : 'Willkommen bei PodFlow – deinem ruhigen, privaten Podcast-Bereich.',
      );

  String get newEpisodes => tr('Neue Folgen');
  String get savedEpisodes => tr('Gespeicherte Episoden');
  String get favoriteShows => tr('Lieblingssendungen');
  String get newFromFavoriteShows => tr('Neues von meinen Lieblingssendungen');
  String get surpriseList => tr('Überraschungsliste');
  String get discover => tr('Entdecken');
  String chartsForRegion(String region) =>
      tr('Beliebt in {region}', params: {'region': region});
  String get chartsIntl => tr('International');

  String get defaultEpisodeLimitTitle =>
      tr('Standard Episodenlimit pro Sendung');

  String get defaultEpisodeLimitHint => tr(
        isSie
            ? 'Legen Sie fest, wie viele Folgen pro Sendung standardmäßig behalten werden (ohne Limit = unbegrenzt).'
            : 'Leg fest, wie viele Folgen pro Sendung standardmäßig behalten werden (ohne Limit = unbegrenzt).',
      );

  String get episodeLimitsTitle => tr('Episoden-Limit pro Podcast');

  String get searchHint => tr(
        'Einstellungen durchsuchen (z. B. Sprache, Du/Sie, Farbe, Limit)...',
      );

  String get noSearchResults => tr(
        isSie
            ? 'Es wurden keine passenden Einstellungen gefunden.'
            : 'Keine passenden Einstellungen gefunden.',
      );
}
