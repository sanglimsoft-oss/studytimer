import 'dart:io';
import 'dart:ui';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Hands a CSV file to the system share sheet.
typedef ShareCsv = Future<void> Function(String csv, Rect? origin);

Future<void> shareCsvFile(String csv, Rect? origin) async {
  final directory = await getTemporaryDirectory();
  final file = File('${directory.path}/study-sessions.csv');
  await file.writeAsString(csv, flush: true);
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(file.path, mimeType: 'text/csv')],
      sharePositionOrigin: origin,
    ),
  );
}
