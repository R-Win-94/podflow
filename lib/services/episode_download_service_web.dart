import 'package:http/http.dart' as http;

import '../models/episode_item.dart';

class EpisodeDownloadService {
  final http.Client _client;
  final Duration timeout;

  EpisodeDownloadService({
    http.Client? client,
    this.timeout = const Duration(seconds: 30),
  }) : _client = client ?? http.Client();

  Future<String> download(
    EpisodeItem episode, {
    void Function(double? progress)? onProgress,
  }) {
    throw UnsupportedError(
      'Offline-Downloads sind in der Webversion nicht verfügbar.',
    );
  }

  Future<void> delete(String downloadPath) {
    throw UnsupportedError(
      'Offline-Downloads sind in der Webversion nicht verfügbar.',
    );
  }

  Future<void> deleteAllDownloads() async {}

  void dispose() {
    _client.close();
  }
}
