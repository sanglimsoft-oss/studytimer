# studytimer_core

Core logic of the SanglimSoft Study Focus Timer app, in pure Dart with no dependencies.

- Count-up, countdown and focus/break interval timers computed from timestamps, so they survive the app being killed
- Upcoming alarm times for scheduling notifications
- Subjects and study sessions, with editing and overlap checks
- Daily, weekly and monthly totals, split at midnight, with daily goals and streaks
- CSV export (RFC 4180) that disarms spreadsheet formulas

```dart
import 'package:studytimer_core/studytimer_core.dart';

void main() {
  final plan = TimerPlan.intervals(
    focus: const Duration(minutes: 25),
    shortBreak: const Duration(minutes: 5),
    rounds: 4,
  );
  final timer = TimerState.idle(plan).start(DateTime.now());

  // Later, possibly after a restart from timer.toJson():
  final now = DateTime.now();
  final sessions = [
    for (final (i, range) in timer.focusRanges(now).indexed)
      if (range.end.isAfter(range.start))
        Session(id: 's$i', subjectId: 'math', start: range.start, end: range.end),
  ];
  print(Statistics(sessions).week(const DayCalendar.local().dateOf(now)).total);
}
```

## Limits

- The package computes alarm times; showing notifications is up to your app.
- Timing follows the device clock. If the clock is changed while a timer runs, the elapsed time changes with it (it never goes below zero).
- `DayCalendar` uses the device time zone or a fixed offset; named time zones are not supported. Past sessions are dated by the current zone rules.
- Overlapping sessions, if allowed, are counted twice in statistics.

## License

Apache-2.0. The SanglimSoft name, app names and icons are not included; see `NOTICE`.
