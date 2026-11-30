import 'package:flutter_test/flutter_test.dart';
import 'package:podflow/models/app_settings.dart';

void main() {
  test('playback speed is stored and old settings default to normal speed', () {
    final settings = const PodFlowSettings(playbackSpeed: 1.5);
    final restored = PodFlowSettings.fromJson(settings.toJson());
    final oldSettings = PodFlowSettings.fromJson(const {});

    expect(restored.playbackSpeed, 1.5);
    expect(oldSettings.playbackSpeed, 1.0);
  });
}
