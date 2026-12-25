import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:sanglimsoft_design/sanglimsoft_design.dart';

import 'core/strings.dart';
import 'features/home/home_page.dart';
import 'state/app_controller.dart';

class App extends StatefulWidget {
  const App({super.key, this.locale});

  /// Overrides the device language; used by tests.
  final Locale? locale;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  final _messenger = GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    saveFailed.addListener(_warn);
  }

  @override
  void dispose() {
    saveFailed.removeListener(_warn);
    super.dispose();
  }

  void _warn() {
    final messenger = _messenger.currentState;
    if (messenger == null) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          messenger.context.t(
            'Could not save. Check free storage.',
            '저장하지 못했습니다. 저장 공간을 확인하세요.',
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      builder: (context, child) => GestureDetector(
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: child,
      ),
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messenger,
      locale: widget.locale,
      supportedLocales: const [Locale('en'), Locale('ko')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: sanglimTheme(Brightness.light),
      darkTheme: sanglimTheme(Brightness.dark),
      home: const HomePage(),
    );
  }
}

/// Shown when the data directory cannot be read at all.
class LoadFailedApp extends StatelessWidget {
  const LoadFailedApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    supportedLocales: const [Locale('en'), Locale('ko')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: Scaffold(
      body: Center(
        child: Builder(
          builder: (context) => Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              context.t(
                'Could not read your data. Restart the app.',
                '기록을 읽지 못했습니다. 앱을 다시 실행해 주세요.',
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    ),
  );
}
