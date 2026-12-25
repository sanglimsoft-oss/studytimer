// Walks through the main screens with made-up data. To save them for the README:
// SHOTS=1 flutter test test/readme
import 'package:flutter_test/flutter_test.dart';
import 'package:studytimer/data/app_data.dart';
import 'package:studytimer_core/studytimer_core.dart';

import '../app_test.dart' show Harness, settle, tap;
import 'shot.dart';

final _subjects = [
  Subject(id: 'm', name: 'Math', color: 0xFF3D7A68),
  Subject(id: 'h', name: 'History', color: 0xFFB0703A),
  Subject(id: 's', name: 'Spanish', color: 0xFF4F6FB0),
  Subject(id: 'b', name: 'Biology', color: 0xFF8A5A9E),
];

/// A few weeks of study, ending on the fixed day of the pictures.
SessionLog _log() {
  const days = <int, List<(String, int, int)>>{
    14: [('m', 9, 50), ('h', 14, 30)],
    15: [('s', 8, 25), ('m', 16, 45)],
    16: [('b', 10, 60)],
    17: [('m', 9, 40), ('s', 19, 30)],
    18: [('h', 11, 55)],
    19: [('b', 13, 35)],
    21: [('m', 9, 75), ('h', 14, 40), ('s', 20, 20)],
    22: [('b', 9, 50), ('m', 15, 65)],
    23: [('m', 8, 50), ('s', 11, 25), ('h', 13, 15)],
  };
  var n = 0;
  return SessionLog([
    for (final MapEntry(key: day, value: list) in days.entries)
      for (final (subject, hour, minutes) in list)
        Session(
          id: 'x${n++}',
          subjectId: subject,
          start: DateTime(2026, 12, day, hour),
          end: DateTime(2026, 12, day, hour, minutes),
        ),
  ]);
}

void main() {
  setUpAll(loadShotFonts);

  testWidgets('screenshots', (tester) async {
    usePhone(tester);
    final h = Harness()..now = DateTime(2026, 12, 23, 16);
    final data = AppData(
      subjects: _subjects,
      log: _log(),
      settings: const Settings(alerts: false),
    );
    await tester.pumpWidget(h.app(data));
    await settle(tester);
    await saveShot(tester, 'home');

    await tap(tester, find.byTooltip('Start').first);
    h.now = h.now.add(const Duration(minutes: 38, seconds: 12));
    await settle(tester);
    await saveShot(tester, 'timer');

    await tester.pumpWidget(h.app(data));
    await settle(tester);
    await tap(tester, find.byTooltip('Statistics'));
    await saveShot(tester, 'stats');
  });
}
