import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

class PodFlowUpdateInfo {
  const PodFlowUpdateInfo({
    required this.version,
    required this.releaseUrl,
    this.assetUrl,
  });

  final String version;
  final String releaseUrl;
  final String? assetUrl;
}

Future<PodFlowUpdateInfo?> checkForPodFlowUpdate(String currentVersion) async {
  final uri = Uri.parse(
    'https://api.github.com/repos/R-Win-94/podflow/releases/latest',
  );
  final response = await http.get(uri, headers: const {
    'Accept': 'application/vnd.github+json'
  }).timeout(const Duration(seconds: 20));
  if (response.statusCode < 200 || response.statusCode >= 300) return null;

  final decoded = jsonDecode(response.body);
  if (decoded is! Map<String, dynamic>) return null;
  final tag = (decoded['tag_name'] as String? ?? '').trim();
  final version = tag.startsWith('v') ? tag.substring(1) : tag;
  if (version.isEmpty || !_isNewerVersion(version, currentVersion)) return null;

  final releaseUrl = (decoded['html_url'] as String?) ??
      'https://github.com/R-Win-94/podflow/releases';
  String? assetUrl;
  final assets = decoded['assets'];
  if (assets is List) {
    for (final item in assets) {
      if (item is! Map) continue;
      final name = (item['name'] as String? ?? '').toLowerCase();
      final downloadUrl = item['browser_download_url'] as String?;
      if (downloadUrl == null) continue;
      if (Platform.isWindows && name.endsWith('.exe')) {
        final processArch = (Platform.environment['PROCESSOR_ARCHITEW6432'] ??
                Platform.environment['PROCESSOR_ARCHITECTURE'] ??
                '')
            .toLowerCase();
        final dartArch = Platform.version.toLowerCase();
        final arch = processArch.contains('arm64') || dartArch.contains('arm64')
            ? 'arm64'
            : 'x64';
        if (name.contains(arch)) {
          assetUrl = downloadUrl;
          break;
        }
      } else if (Platform.isLinux && name.endsWith('.appimage')) {
        assetUrl = downloadUrl;
        break;
      }
    }
  }
  return PodFlowUpdateInfo(
    version: version,
    releaseUrl: releaseUrl,
    assetUrl: assetUrl,
  );
}

Future<void> openPodFlowRelease(PodFlowUpdateInfo update) async {
  await launchUrl(
    Uri.parse(update.releaseUrl),
    mode: LaunchMode.externalApplication,
  );
}

Future<String?> downloadAndPreparePodFlowUpdate(
  PodFlowUpdateInfo update,
) async {
  final assetUrl = update.assetUrl;
  if (assetUrl == null) return null;
  final response =
      await http.get(Uri.parse(assetUrl)).timeout(const Duration(minutes: 10));
  if (response.statusCode < 200 || response.statusCode >= 300) return null;

  final temp = await getTemporaryDirectory();
  final extension = Platform.isWindows ? 'exe' : 'AppImage';
  final file = File(
    '${temp.path}${Platform.pathSeparator}PodFlow-${update.version}.$extension',
  );
  await file.writeAsBytes(response.bodyBytes, flush: true);
  return file.path;
}

Future<void> executePodFlowUpdater(String path) async {
  if (Platform.isWindows) {
    await Process.start(
      path,
      const ['/VERYSILENT', '/NORESTART', '/SUPPRESSMSGBOXES'],
      mode: ProcessStartMode.detached,
    );
  } else if (Platform.isLinux) {
    await Process.run('chmod', ['+x', path]);
    await Process.start(path, const [], mode: ProcessStartMode.detached);
  }
}

bool _isNewerVersion(String candidate, String current) {
  int parsePart(String value) =>
      int.tryParse(value.replaceAll(RegExp(r'[^0-9].*$'), '')) ?? 0;
  final c = candidate.split('.').map(parsePart).toList();
  final n = current.split('.').map(parsePart).toList();
  for (var i = 0; i < 3; i++) {
    final cv = i < c.length ? c[i] : 0;
    final nv = i < n.length ? n[i] : 0;
    if (cv != nv) return cv > nv;
  }
  return false;
}
