import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:podflow/l10n/strings.dart';
import 'package:podflow/models/app_settings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('CSV translations are available and replace placeholders', () async {
    final csv = await rootBundle.loadString('assets/l10n/translations.csv');
    final expectedQueues = {
      'Deutsch': 'Warteschlange (3)',
      'English(UK)': 'Queue (3)',
      'Francais': "File d'attente (3)",
    };

    for (final entry in expectedQueues.entries) {
      final strings = PodFlowStrings.fromCsv(
        csv,
        language: entry.key,
        formality: FormalityStyle.personalDu,
      );
      expect(strings.availableLanguages, contains(entry.key));
      expect(
        strings.tr(
          'Warteschlange ({count})',
          params: const {'count': '3'},
        ),
        entry.value,
      );
    }

    final saxon = PodFlowStrings.fromCsv(
      csv,
      language: 'Deutsch',
      formality: FormalityStyle.personalDu,
      saxonDialect: true,
    );
    expect(
      saxon.availableLanguages,
      isNot(contains('Säggssch')),
    );

    final french = PodFlowStrings.fromCsv(
      csv,
      language: 'Francais',
      formality: FormalityStyle.personalDu,
    );
    expect(french.episodeLimitLabel(3), '3 épisodes');
    expect(french.languageDisplayName('Francais'), 'Français');
  });

  test('relative dates use the selected language', () async {
    final csv = await rootBundle.loadString('assets/l10n/translations.csv');
    final strings = PodFlowStrings.fromCsv(
      csv,
      language: 'Francais',
      formality: FormalityStyle.personalDu,
    );
    final yesterday = DateTime(2026, 1, 1).millisecondsSinceEpoch;

    expect(
      strings.relativeDate(
        yesterday,
        now: DateTime(2026, 1, 2),
      ),
      'Hier',
    );
    expect(
      strings.relativeDate(
        DateTime(2026, 1, 3).millisecondsSinceEpoch,
        now: DateTime(2026, 1, 2),
      ),
      'Demain',
    );
  });
}
