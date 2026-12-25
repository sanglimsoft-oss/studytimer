import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'app_data.dart';

/// Where [AppData] is kept.
abstract interface class Storage {
  Future<AppData> load();
  Future<void> save(AppData data);
}

/// One JSON file in the app's private directory.
final class FileStorage implements Storage {
  FileStorage({this.directory = getApplicationSupportDirectory});

  final Future<Directory> Function() directory;

  Future<File> _file() async =>
      File('${(await directory()).path}/studytimer.json');

  @override
  Future<AppData> load() async {
    final file = await _file();
    if (!await file.exists()) return AppData();
    try {
      return AppData.fromJson(jsonDecode(await file.readAsString()));
    } on Object {
      // Keep the unreadable file instead of overwriting it.
      await file.rename(
        '${file.path}.corrupt-${DateTime.now().millisecondsSinceEpoch}',
      );
      return AppData();
    }
  }

  @override
  Future<void> save(AppData data) async {
    final file = await _file();
    await file.parent.create(recursive: true);
    // Write aside and rename, so a killed app never leaves half a file.
    final next = File('${file.path}.tmp');
    await next.writeAsString(jsonEncode(data.toJson()), flush: true);
    await next.rename(file.path);
  }
}
