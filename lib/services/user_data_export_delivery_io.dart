import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;

Future<String?> saveExportArchive(Uint8List bytes, String fileName) async {
  if (!Platform.isAndroid &&
      !Platform.isIOS &&
      !Platform.isLinux &&
      !Platform.isMacOS &&
      !Platform.isWindows) {
    return null;
  }

  String? directoryPath;
  try {
    directoryPath = await FilePicker.platform.getDirectoryPath(
      dialogTitle: 'Ordner für den Nutzerdatenexport auswählen',
    );
  } on Exception catch (error) {
    throw StateError('Ordnerzugriff wurde nicht bereitgestellt: $error');
  }
  if (Platform.isAndroid) {
    final initialDirectory =
        directoryPath == null || directoryPath.trim().isEmpty
            ? null
            : directoryPath;
    final path = await FilePicker.platform.saveFile(
      dialogTitle: 'Nutzerdatenexport speichern',
      fileName: fileName,
      initialDirectory: initialDirectory,
      type: FileType.custom,
      allowedExtensions: const ['zip'],
      bytes: bytes,
    );
    if (path == null) return null;
    return path;
  }

  if (directoryPath == null || directoryPath.trim().isEmpty) return null;

  final file = File(p.join(directoryPath, fileName));
  await file.writeAsBytes(bytes, flush: true);
  if (!await file.exists()) {
    throw StateError(
        'Die Datei konnte im gewählten Ordner nicht erstellt werden.');
  }
  return file.path;
}

Future<String?> shareExportArchive(Uint8List bytes, String fileName) async {
  final directory = await getTemporaryDirectory();
  final file = File('${directory.path}${Platform.pathSeparator}$fileName');
  await file.writeAsBytes(bytes, flush: true);
  await Share.shareXFiles(
    [XFile(file.path)],
    subject: 'PodFlow Nutzerdatenexport',
  );
  return file.path;
}

Future<Uint8List?> readExportDownload(String path) async {
  final file = File(path);
  if (!await file.exists()) return null;
  return file.readAsBytes();
}

Future<Uint8List?> pickExportArchive() async {
  final result = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: const ['zip'],
    withData: true,
  );
  if (result == null || result.files.isEmpty) return null;
  final file = result.files.single;
  if (file.bytes != null) return file.bytes;
  if (file.path == null) return null;
  return File(file.path!).readAsBytes();
}

Future<Map<String, String>> restoreExportDownloads(
  Archive archive,
  Map<String, String> downloadFiles,
) async {
  final supportDir = await getApplicationSupportDirectory();
  final directory = Directory(p.join(supportDir.path, 'downloads'));
  await directory.create(recursive: true);
  final restored = <String, String>{};
  for (final entry in downloadFiles.entries) {
    final file = archive.findFile(entry.value);
    if (file == null) continue;
    final originalName = entry.value.split('/').last;
    final destination = File(p.join(directory.path, originalName));
    await destination.writeAsBytes(file.content as List<int>, flush: true);
    restored[entry.key] = destination.path;
  }
  return restored;
}
