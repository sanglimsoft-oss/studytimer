import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studytimer/app.dart';
import 'package:studytimer/data/alerts.dart';
import 'package:studytimer/data/app_data.dart';
import 'package:studytimer/data/storage.dart';
import 'package:studytimer/features/stats/stats_page.dart';
import 'package:studytimer/state/app_controller.dart';
import 'package:studytimer_core/studytimer_core.dart';

/// Stores the JSON text, so every save is also a round trip.
class MemoryStorage implements Storage {
  String? text;

  @override
  Future<AppData> load() async =>
      text == null ? AppData() : AppData.fromJson(jsonDecode(text!));

  @override
  Future<void> save(AppData data) async => text = jsonEncode(data.toJson());
}

class FakeAlerts implements Alerts {
  int asked = 0;
  List<Alert> pending = [];

  @override
  Future<bool> requestPermission() async {
    asked++;
    return true;
  }

  @override
  Future<void> replace(List<Alert> alerts) async => pending = alerts;
}

class Harness {
  final storage = MemoryStorage();
  final alerts = FakeAlerts();
  final shared = <String>[];
  DateTime now = DateTime(2026, 12, 23, 10);

  Widget app(AppData data, {String language = 'en'}) => ProviderScope(
    key: UniqueKey(),
    overrides: [
      initialDataProvider.overrideWithValue(data),
      storageProvider.overrideWithValue(storage),
      alertsProvider.overrideWithValue(alerts),
      clockProvider.overrideWithValue(() => now),
      shareCsvProvider.overrideWithValue((csv, _) async => shared.add(csv)),
    ],
    child: App(locale: Locale(language)),
  );
}

final math = Subject(id: 'm', name: 'Math', color: 0xFF3D7A68);

Session session(String id, DateTime start, int minutes) => Session(
  id: id,
  subjectId: 'm',
  start: start,
  end: start.add(Duration(minutes: minutes)),
);

/// A period button; weekday axis labels can repeat its text.
Finder period(String text) => find.descendant(
  of: find.byType(SegmentedButton<Period>),
  matching: find.text(text),
);

/// The timer page redraws periodically, so settle by fixed steps.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await settle(tester);
}

void main() {
  testWidgets('add subject, time it, survive a restart, save', (tester) async {
    final h = Harness();
    await tester.pumpWidget(h.app(AppData()));
    await tap(tester, find.text('Add subject'));
    await tester.enterText(find.byType(TextField), 'Math');
    await tester.pump();
    await tap(tester, find.text('Save'));
    await tap(tester, find.byTooltip('Start'));
    expect(find.text('00:00'), findsOneWidget);

    h.now = h.now.add(const Duration(minutes: 10));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('10:00'), findsOneWidget);

    // Killed and reopened half an hour later.
    final stored = await h.storage.load();
    await tester.pumpWidget(const SizedBox());
    h.now = h.now.add(const Duration(minutes: 30));
    await tester.pumpWidget(h.app(stored));
    await settle(tester);
    expect(find.text('40:00'), findsOneWidget);

    await tap(tester, find.text('Finish'));
    expect(find.text('Session complete'), findsOneWidget);
    expect(h.alerts.asked, 0);
    await tester.enterText(find.byType(TextField), 'chapter 1');
    await tap(tester, find.text('Save'));

    final saved = await h.storage.load();
    expect(saved.timer, isNull);
    expect(saved.log.sessions.single.duration, const Duration(minutes: 40));
    expect(saved.log.sessions.single.memo, 'chapter 1');
    expect(h.alerts.asked, 1);
    expect(find.text('40m'), findsWidgets);
  });

  testWidgets('countdown schedules an alert and finishes itself', (
    tester,
  ) async {
    final h = Harness();
    final data = AppData(
      subjects: [math],
      settings: const Settings(mode: TimerMode.countDown, countdownMinutes: 1),
    );
    await tester.pumpWidget(h.app(data));
    await tap(tester, find.byTooltip('Start'));
    // Asked before the first countdown can run out.
    expect(h.alerts.asked, 1);
    expect(
      h.alerts.pending.single.at,
      h.now.toUtc().add(const Duration(minutes: 1)),
    );
    await tap(tester, find.text('Pause'));
    expect(h.alerts.pending, isEmpty);
    await tap(tester, find.text('Resume'));
    expect(h.alerts.pending, hasLength(1));
    h.now = h.now.add(const Duration(minutes: 5));
    await settle(tester);
    expect(find.text('Session complete'), findsOneWidget);
    expect(find.text('1m'), findsOneWidget);
  });

  testWidgets('intervals leave breaks out of the record', (tester) async {
    final h = Harness();
    final data = AppData(
      subjects: [math],
      settings: const Settings(mode: TimerMode.intervals, alerts: false),
    );
    await tester.pumpWidget(h.app(data));
    await tap(tester, find.byTooltip('Start'));
    h.now = h.now.add(const Duration(minutes: 27));
    await settle(tester);
    expect(find.text('Break'), findsOneWidget);
    expect(find.text('03:00'), findsOneWidget);
    await tap(tester, find.text('Finish'));
    await tap(tester, find.text('Save'));
    final saved = await h.storage.load();
    expect(saved.log.sessions.single.duration, const Duration(minutes: 25));
  });

  testWidgets('week total equals the sessions; edit, delete, export', (
    tester,
  ) async {
    final h = Harness();
    final data = AppData(
      subjects: [math],
      log: SessionLog([
        session('a', DateTime(2026, 12, 21, 9), 30),
        session('b', DateTime(2026, 12, 22, 9), 45),
        session('old', DateTime(2026, 11, 2, 9), 60),
      ]),
    );
    await tester.pumpWidget(h.app(data));
    await tap(tester, find.byTooltip('Statistics'));
    Text total() =>
        tester.widget<Text>(find.byKey(const ValueKey('period-total')));
    expect(total().data, '1h 15m');
    final bar = tester.getSize(find.byKey(const ValueKey('bar-2026-12-22')));
    expect(bar.width, greaterThan(0));
    expect(bar.height, greaterThan(0));

    final row = find.byKey(const ValueKey('session-b'));
    await tester.scrollUntilVisible(row, 200);
    await tap(tester, row);
    await tester.enterText(find.byType(TextField), 'note');
    await tap(tester, find.text('Save'));
    expect((await h.storage.load()).log.sessions.last.memo, 'note');

    await tap(tester, row);
    await tap(tester, find.byTooltip('Delete'));
    await tap(tester, find.widgetWithText(TextButton, 'Delete'));
    expect((await h.storage.load()).log.sessions, hasLength(2));

    await tester.pageBack();
    await settle(tester);
    await tap(tester, find.byTooltip('Settings'));
    final export = find.text('Export records (CSV)');
    await tester.scrollUntilVisible(export, 200);
    await tap(tester, export);
    expect(h.shared.single, startsWith('\u{FEFF}date,start'));
    expect(h.shared.single, contains('Math'));
  });

  testWidgets('a subject changes name and color', (tester) async {
    final h = Harness();
    final data = AppData(
      subjects: [math],
      log: SessionLog([session('a', DateTime(2026, 12, 21, 9), 30)]),
    );
    await tester.pumpWidget(h.app(data));
    await tap(tester, find.byTooltip('Edit subject'));
    expect(find.text('Delete subject'), findsNothing);
    await tester.enterText(find.byType(TextField), 'Physics');
    await tap(tester, find.byTooltip('Color 2'));
    await tap(tester, find.text('Save'));
    final subject = (await h.storage.load()).subjects.single;
    expect(subject.name, 'Physics');
    expect(subject.color, 0xFF4A6FA5);
  });

  test('the data file round-trips and a broken one is kept', () async {
    final directory = await Directory.systemTemp.createTemp('studytimer');
    addTearDown(() => directory.delete(recursive: true));
    final storage = FileStorage(directory: () async => directory);
    await storage.save(AppData(subjects: [math]));
    expect((await storage.load()).subjects.single, math);
    await File('${directory.path}/studytimer.json').writeAsString('{');
    expect((await storage.load()).subjects, isEmpty);
    expect(
      directory.listSync().single.path,
      contains('studytimer.json.corrupt-'),
    );
  });

  for (final language in ['en', 'ko']) {
    testWidgets('no overflow at 360x640 ($language)', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final en = language == 'en';
      final long = en
          ? 'Advanced organic chemistry revision'
          : '고급 유기화학 총정리와 기출문제 복습 노트';
      final h = Harness();
      final subject = Subject(id: 'm', name: long, color: 0xFF3D7A68);
      final data = AppData(
        subjects: [subject],
        log: SessionLog([
          session('a', DateTime(2026, 12, 21, 9), 605),
          session('b', DateTime(2026, 12, 23, 1), 75),
        ]),
        settings: const Settings(mode: TimerMode.intervals, rounds: 24),
      );
      await tester.pumpWidget(h.app(data, language: language));
      await settle(tester);

      Future<void> back() async {
        await tester.tap(find.byType(BackButton).last);
        await settle(tester);
      }

      Future<void> scrollThrough() async {
        for (var i = 0; i < 6; i++) {
          await tester.drag(
            find.byType(Scrollable).first,
            const Offset(0, -300),
          );
          await settle(tester);
        }
      }

      await tap(tester, find.byTooltip(en ? 'Statistics' : '통계'));
      await tap(tester, period(en ? 'Month' : '월'));
      await tap(tester, period(en ? 'Week' : '주'));
      final row = find.byKey(const ValueKey('session-a'));
      await tester.scrollUntilVisible(row, 200);
      await tap(tester, row);
      await scrollThrough();
      await back();
      await back();

      await tap(tester, find.byTooltip(en ? 'Settings' : '설정'));
      await scrollThrough();
      await back();

      await tap(tester, find.byTooltip(en ? 'Edit subject' : '과목 편집'));
      await scrollThrough();
      await back();

      await tap(tester, find.byTooltip(en ? 'Start' : '시작'));
      h.now = h.now.add(const Duration(hours: 2));
      await settle(tester);
      await tap(tester, find.text(en ? 'Finish' : '종료'));
      await scrollThrough();
      await back();
      await scrollThrough();
      expect(tester.takeException(), isNull);
    });
  }
}
