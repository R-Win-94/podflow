import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';

class SettingsStorage {
  static const _settingsKey = 'podflow_settings';

  Future<PodFlowSettings> loadSettings() async {
    final preferences = await SharedPreferences.getInstance();
    final content = preferences.getString(_settingsKey);
    if (content == null || content.trim().isEmpty) {
      return const PodFlowSettings();
    }

    final decoded = jsonDecode(content);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Ungültige PodFlow-Einstellungen.');
    }
    return PodFlowSettings.fromJson(decoded);
  }

  Future<void> saveSettings(PodFlowSettings settings) async {
    final preferences = await SharedPreferences.getInstance();
    final saved =
        await preferences.setString(_settingsKey, jsonEncode(settings.toJson()));
    if (!saved) {
      throw StateError('Die Einstellungen konnten nicht gespeichert werden.');
    }
  }

  Future<void> deleteSettings() async {
    final preferences = await SharedPreferences.getInstance();
    final removed = await preferences.remove(_settingsKey);
    if (!removed) {
      throw StateError('Die Einstellungen konnten nicht gelöscht werden.');
    }
  }
}
