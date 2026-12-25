# Study Focus Timer

Open-source app by SanglimSoft for iOS and Android. 한국어 이름: 공부 & 집중 타이머

Time your study by subject and look back by day, week and month. No ads, no account,
no network use: everything stays on the device. English and Korean.

| Today | Timer | Statistics |
|---|---|---|
| <img src="docs/home.png" width="240" alt="Today's study time and subjects"> | <img src="docs/timer.png" width="240" alt="Timer running for a subject"> | <img src="docs/stats.png" width="240" alt="Weekly totals by day and subject"> |

## Features

- Subjects with a name and color; archive the ones you no longer use
- Count up, countdown, or repeating focus / break intervals
- The timer is computed from timestamps, so it survives the screen turning off or the app being closed
- A summary with a memo when you finish; edit or delete any record later, or add one by hand
- Totals and bars per day, week and month, by subject
- Daily goal with a streak count
- Notifications when a timer or interval ends (permission is asked when you first start a countdown or interval timer, or after your first session).
  On Android they are scheduled without the exact-alarm permission, so power saving can delay them.
- CSV export of all records through the system share sheet

## Layout

- `lib/` — the Flutter app
- `packages/studytimer_core/` — timer, log, statistics and CSV logic in pure Dart

## Build

iOS 15.0 or later. The Android build needs SDK 37.

```sh
flutter pub get
flutter run
flutter test
(cd packages/studytimer_core && dart pub get && dart test)
```

## License

Apache-2.0. The SanglimSoft name, the app name and the icons are not included; see `NOTICE`.
