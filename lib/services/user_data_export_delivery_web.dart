// ignore_for_file: deprecated_member_use, avoid_web_libraries_in_flutter

import 'dart:html' as html;
import 'dart:async';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:archive/archive.dart';

Future<String?> saveExportArchive(Uint8List bytes, String fileName) async {
  final blob = html.Blob([bytes], 'application/zip');
  final url = html.Url.createObjectUrlFromBlob(blob);
  final anchor = html.AnchorElement(href: url)
    ..download = fileName
    ..style.display = 'none';
  html.document.body?.children.add(anchor);
  anchor.click();
  anchor.remove();
  html.Url.revokeObjectUrl(url);
  return fileName;
}

Future<String?> shareExportArchive(Uint8List bytes, String fileName) async =>
    saveExportArchive(bytes, fileName);

Future<Uint8List?> readExportDownload(String path) async => null;

Future<Uint8List?> pickExportArchive() async {
  final result = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: const ['zip'],
    withData: true,
  );
  if (result == null || result.files.isEmpty) return null;
  return result.files.single.bytes;
}

Future<Map<String, String>> restoreExportDownloads(
  Archive archive,
  Map<String, String> downloadFiles,
) async =>
    const {};
