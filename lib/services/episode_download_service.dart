import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/episode_item.dart';

class EpisodeDownloadService {
  final http.Client _client;
  final Directory? _directory;
  final Duration timeout;

  EpisodeDownloadService({
    http.Client? client,
    Directory? directory,
    this.timeout = const Duration(seconds: 30),
  })  : _client = client ?? http.Client(),
        _directory = directory;

  Future<String> download(
    EpisodeItem episode, {
    void Function(double? progress)? onProgress,
  }) async {
    final audioUrl = episode.audioUrl?.trim() ?? '';
    final uri = Uri.tryParse(audioUrl);
    if (uri == null || (!uri.isScheme('http') && !uri.isScheme('https'))) {
      throw const FormatException(
          'Für diese Episode gibt es keine gültige Audio-URL.');
    }

    final directory = _directory ?? await getApplicationSupportDirectory();
    final downloadDirectory = Directory(p.join(directory.path, 'downloads'));
    await downloadDirectory.create(recursive: true);

    final safeId = episode.id.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final requestedExtension = p.extension(uri.path).toLowerCase();
    const supportedExtensions = {
      '.aac',
      '.flac',
      '.m4a',
      '.mp3',
      '.mp4',
      '.ogg',
      '.opus',
      '.wav',
    };
    final extension = supportedExtensions.contains(requestedExtension)
        ? requestedExtension
        : '.audio';
    final destination =
        File(p.join(downloadDirectory.path, '$safeId$extension'));
    if (await destination.exists()) return destination.path;

    final temporary = File('${destination.path}.part');
    final request = http.Request('GET', uri);
    request.headers.addAll(const {
      'User-Agent': 'PodFlow/0.1 (+https://local.podflow.app)',
      'Accept': 'audio/*, application/octet-stream;q=0.9, */*;q=0.8',
    });
    final response = await _client.send(request).timeout(timeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      await response.stream.listen((_) {}).cancel();
      throw http.ClientException(
        'Download fehlgeschlagen (HTTP ${response.statusCode}).',
        uri,
      );
    }

    final sink = temporary.openWrite();
    var receivedBytes = 0;
    var sinkClosed = false;
    try {
      await for (final chunk in response.stream.timeout(timeout)) {
        sink.add(chunk);
        receivedBytes += chunk.length;
        final totalBytes = response.contentLength;
        if (totalBytes != null && totalBytes > 0) {
          onProgress?.call(receivedBytes / totalBytes);
        }
      }
      await sink.flush();
      sinkClosed = true;
      await sink.close();
      if (receivedBytes == 0) {
        throw const FormatException('Der Download war leer.');
      }
      await temporary.rename(destination.path);
      onProgress?.call(1);
      return destination.path;
    } catch (_) {
      if (!sinkClosed) {
        sinkClosed = true;
        await sink.close();
      }
      if (await temporary.exists()) {
        await temporary.delete();
      }
      rethrow;
    }
  }

  Future<void> delete(String downloadPath) async {
    final file = File(downloadPath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<void> deleteAllDownloads() async {
    final directory = _directory ?? await getApplicationSupportDirectory();
    final downloadDirectory = Directory(p.join(directory.path, 'downloads'));
    if (await downloadDirectory.exists()) {
      await downloadDirectory.delete(recursive: true);
    }
  }

  void dispose() {
    _client.close();
  }
}
