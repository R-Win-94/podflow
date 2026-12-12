import 'dart:io';

import 'package:flutter/foundation.dart';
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
