import 'package:flutter_test/flutter_test.dart';
import 'package:podflow/models/app_settings.dart';
import 'package:podflow/models/podcast_feed.dart';
import 'package:podflow/models/country_catalog.dart';

void main() {
  test('country and international chart language mappings are available', () {
    expect(podFlowCountryForCode('DE')?.germanName, 'Deutschland');
    expect(PodFlowSettings.defaultRegionForLanguage('Säggssch'), 'DE');
    expect(
      chartCountryCodesForLanguages(
        const ['Deutsch', 'English(UK)', 'Deutsch'],
      ),
      ['DE', 'GB'],
    );
    final legacy = PodFlowSettings.fromJson(const {'language': 'Säggssch'});
    expect(legacy.language, 'Deutsch');
    expect(legacy.saxonDialect, isTrue);
  });
  test('playback speed is stored and old settings default to normal speed', () {
    final settings = const PodFlowSettings(playbackSpeed: 1.5);
    final restored = PodFlowSettings.fromJson(settings.toJson());
    final oldSettings = PodFlowSettings.fromJson(const {});

    expect(restored.playbackSpeed, 1.5);
    expect(oldSettings.playbackSpeed, 1.0);
  });

  test('surprise list preferences serialize and retain the defaults', () {
    const defaults = PodFlowSettings();
    expect(defaults.onboardingCompleted, isFalse);
    expect(defaults.surpriseListEnabled, isTrue);
    expect(defaults.surpriseTopics, isEmpty);
    expect(defaults.surpriseLanguages, isEmpty);
    expect(defaults.surprisePodcastCount, 3);
    expect(defaults.chartLanguages, isEmpty);

    final settings = PodFlowSettings.fromJson({
      ...defaults.toJson(),
      'language': 'English(UK)',
      'surpriseListEnabled': false,
      'surpriseTopics': ['History', ' history ', 'Science'],
      'surpriseLanguages': ['English(UK)', 'Francais'],
      'surprisePodcastCount': 7,
      'chartLanguages': ['Deutsch', 'English(UK)', 'Deutsch'],
      'onboardingCompleted': true,
    });

    expect(settings.surpriseListEnabled, isFalse);
    expect(settings.surpriseTopics, ['History', 'Science']);
    expect(settings.surpriseLanguages, ['Francais']);
    expect(settings.surprisePodcastCount, 7);
    expect(settings.chartLanguages, ['Deutsch', 'English(UK)']);
    expect(settings.onboardingCompleted, isTrue);
    expect(
      PodFlowSettings.fromJson(settings.toJson()).surprisePodcastCount,
      7,
    );
  });

  test('invalid surprise podcast counts fall back to three', () {
    for (final count in [0, 51, '3']) {
      expect(
        PodFlowSettings.fromJson({'surprisePodcastCount': count})
            .surprisePodcastCount,
        3,
      );
    }
  });

  test('surprise feed marker survives map conversion', () {
    const feed = PodcastFeed(
      id: 'surprise-feed',
      title: 'Surprise podcast',
      feedUrl: 'https://example.com/feed.xml',
      updatedAtEpochMs: 1,
      isSurprise: true,
    );

    expect(PodcastFeed.fromMap(feed.toMap()).isSurprise, isTrue);
  });
}
