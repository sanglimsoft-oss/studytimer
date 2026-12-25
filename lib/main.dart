import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'data/app_data.dart';
import 'data/storage.dart';
import 'state/app_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = FileStorage();
  AppData data;
  try {
    data = await storage.load();
  } on Object catch (e) {
    debugPrint('Loading failed: $e');
    runApp(const LoadFailedApp());
    return;
  }
  runApp(
    ProviderScope(
      overrides: [
        storageProvider.overrideWithValue(storage),
        initialDataProvider.overrideWithValue(data),
      ],
      child: const App(),
    ),
  );
}
