import 'dart:io';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';

Future<void> sharePodFlowText({
  required String subject,
  required String text,
}) async {
  await Share.share(text, subject: subject);
}

Future<void> sharePodFlowFile({
  required String subject,
  required String text,
  required String filePath,
}) async {
  if (kIsWeb) {
    await Share.share(text, subject: subject);
    return;
  }
  final file = File(filePath);
  if (!await file.exists()) {
    await Share.share(text, subject: subject);
    return;
  }
  await Share.shareXFiles(
    [XFile(file.path)],
    subject: subject,
    text: text,
  );
}

Future<String?> savePodFlowText({
  required String subject,
  required String text,
  String fileName = 'PodFlow.txt',
}) async {
  if (kIsWeb) return null;
  final path = await FilePicker.platform.saveFile(
    dialogTitle: 'Speichern unter',
    fileName: fileName,
    type: FileType.custom,
    allowedExtensions: const ['txt'],
    bytes: utf8.encode(text),
  );
  if (path == null) return null;
  final file = File(path);
  await file.writeAsString(text, flush: true);
  return file.path;
}

Future<String?> savePodFlowFile({
  required String subject,
  required String filePath,
  String? fileName,
}) async {
  if (kIsWeb) return null;
  final source = File(filePath);
  if (!await source.exists()) return null;
  final sourceName = fileName ??
      filePath.replaceAll('\\', '/').split('/').last;
  final dot = sourceName.lastIndexOf('.');
  final extension =
      dot > 0 ? sourceName.substring(dot + 1) : null;
  final path = await FilePicker.platform.saveFile(
    dialogTitle: 'Speichern unter',
    fileName: sourceName,
    type: extension == null
        ? FileType.any
        : FileType.custom,
    allowedExtensions:
        extension == null ? null : [extension],
  );
  if (path == null) return null;
  final destination = File(path);
  await destination.writeAsBytes(
    await source.readAsBytes(),
    flush: true,
  );
  return destination.path;
}
