import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:studytimer_core/studytimer_core.dart';

import '../data/alerts.dart';
import '../data/app_data.dart';
import '../data/export.dart';
import '../data/storage.dart';

final initialDataProvider = Provider<AppData>((ref) => AppData());
final storageProvider = Provider<Storage>((ref) => FileStorage());
final alertsProvider = Provider<Alerts>((ref) => LocalAlerts());
final shareCsvProvider = Provider<ShareCsv>((ref) => shareCsvFile);
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
final koreanAlertsProvider = Provider<bool>(
  (ref) => PlatformDispatcher.instance.locale.languageCode == 'ko',
);

/// Set when writing the data file failed.
final saveFailed = ValueNotifier<int>(0);

final appProvider = NotifierProvider<AppController, AppData>(AppController.new);

class AppController extends Notifier<AppData> {
  Future<void> _saving = Future.value();
  Future<void> _alerting = Future.value();
  int _ids = 0;

  @override
  AppData build() => ref.read(initialDataProvider);

  DateTime get now => ref.read(clockProvider)();

  /// Completes when every change so far is written.
  Future<void> get saved => _saving;

  String newId() => '${now.microsecondsSinceEpoch.toRadixString(36)}-${_ids++}';

  void _set(AppData data) {
    state = data;
    final storage = ref.read(storageProvider);
    _saving = _saving.then((_) => storage.save(data)).catchError((Object e) {
      debugPrint('Saving failed: $e');
      saveFailed.value++;
    });
  }

  // Subjects.

  void putSubject(Subject subject) {
    final known = state.subject(subject.id) != null;
    _set(
      state.copyWith(
        subjects: [
          for (final old in state.subjects)
            old.id == subject.id ? subject : old,
          if (!known) subject,
        ],
      ),
    );
  }

  bool canDeleteSubject(String id) =>
      state.timer?.subjectId != id &&
      !state.log.sessions.any((s) => s.subjectId == id);

  void deleteSubject(String id) {
    if (!canDeleteSubject(id)) return;
    _set(
      state.copyWith(
        subjects: [
          for (final s in state.subjects)
            if (s.id != id) s,
        ],
      ),
    );
  }

  // Sessions.

  /// Records study the timer did not measure.
  void addSession(Session session) =>
      _set(state.copyWith(log: state.log.add(session, allowOverlap: true)));

  void updateSession(Session session) =>
      _set(state.copyWith(log: state.log.update(session, allowOverlap: true)));

  void deleteSession(String id) =>
      _set(state.copyWith(log: state.log.remove(id)));

  // Settings.

  void updateSettings(Settings settings) {
    final alertsChanged = settings.alerts != state.settings.alerts;
    _set(state.copyWith(settings: settings));
    if (alertsChanged) refreshAlerts();
  }

  /// Turns notifications on or off; returns false when the system refused.
  Future<bool> setAlerts(bool on) async {
    var granted = true;
    if (on) granted = await _ask();
    updateSettings(
      state.settings.copyWith(
        alerts: on && granted,
        askedPermission: on ? true : null,
      ),
    );
    return granted;
  }

  Future<bool> _ask() async {
    try {
      return await ref.read(alertsProvider).requestPermission();
    } on Object catch (e) {
      debugPrint('Permission request failed: $e');
      return false;
    }
  }

  // Timer.

  void startTimer(String subjectId) {
    if (state.timer != null) return;
    final timer = TimerState.idle(state.settings.plan).start(now);
    _setTimer(ActiveTimer(subjectId, timer));
    // A timer with an end needs the permission before it runs out.
    if (timer.plan.mode != TimerMode.countUp) unawaited(_askOnce());
  }

  /// Asks for notification permission the first time it is of use.
  Future<void> _askOnce() async {
    if (!state.settings.alerts || state.settings.askedPermission) return;
    _set(
      state.copyWith(settings: state.settings.copyWith(askedPermission: true)),
    );
    final granted = await _ask();
    if (!ref.mounted) return;
    // Reschedules what was refused before the permission, or turns the
    // switch off so that it does not promise alerts that never come.
    updateSettings(state.settings.copyWith(alerts: granted));
    if (granted) await refreshAlerts();
  }

  void pauseTimer() => _move(TimerStatus.running, (t) => t.pause(now));

  void resumeTimer() => _move(TimerStatus.paused, (t) => t.resume(now));

  void stopTimer() {
    final status = state.timer?.state.status;
    if (status == TimerStatus.running || status == TimerStatus.paused) {
      _setTimer(
        ActiveTimer(state.timer!.subjectId, state.timer!.state.stop(now)),
      );
    }
  }

  /// Stops a timer that has run to its end.
  void sync() {
    final timer = state.timer;
    if (timer == null || timer.state.status != TimerStatus.running) return;
    if (!timer.state.isFinished(now)) return;
    // The end notification stays; nothing else is pending.
    _set(
      state.copyWith(
        timer: () => ActiveTimer(timer.subjectId, timer.state.stop(now)),
      ),
    );
  }

  void _move(TimerStatus from, TimerState Function(TimerState) change) {
    sync();
    final timer = state.timer;
    if (timer == null || timer.state.status != from) return;
    _setTimer(ActiveTimer(timer.subjectId, change(timer.state)));
  }

  void _setTimer(ActiveTimer? timer) {
    _set(state.copyWith(timer: () => timer));
    refreshAlerts();
  }

  /// Study ranges of the current timer that are long enough to keep.
  List<TimeRange> focusRanges() => [
    for (final range
        in state.timer?.state.focusRanges(now) ?? const <TimeRange>[])
      if (range.duration >= const Duration(seconds: 1)) range,
  ];

  /// Records the stopped timer; true when this reached today's goal.
  bool saveTimer({required String subjectId, required String memo}) {
    if (state.timer?.state.status != TimerStatus.stopped) return false;
    final goal = state.settings.goal;
    final before = todayTotal();
    var log = state.log;
    for (final range in focusRanges()) {
      log = log.add(
        Session(
          id: newId(),
          subjectId: subjectId,
          start: range.start,
          end: range.end,
          memo: memo.trim(),
        ),
        allowOverlap: true,
      );
    }
    final added = log.sessions.length > state.log.sessions.length;
    _set(state.copyWith(log: log, timer: () => null));
    // Ask only after a first session, never before the app proved useful.
    if (added) unawaited(_askOnce());
    return goal != null && before < goal && todayTotal() >= goal;
  }

  void discardTimer() => _setTimer(null);

  Duration todayTotal() {
    const calendar = DayCalendar.local();
    return Statistics(state.log.sessions).day(calendar.dateOf(now)).total;
  }

  /// Reschedules notifications to match the timer and settings.
  Future<void> refreshAlerts() {
    final alerts = _upcoming();
    final service = ref.read(alertsProvider);
    return _alerting = _alerting
        .then((_) => service.replace(alerts))
        .catchError((Object e) => debugPrint('Notifications failed: $e'));
  }

  List<Alert> _upcoming() {
    final timer = state.timer;
    if (timer == null || !state.settings.alerts) return const [];
    final ko = ref.read(koreanAlertsProvider);
    final name = state.subject(timer.subjectId)?.name ?? '';
    // iOS keeps at most 64 pending notifications.
    return [
      for (final alarm in timer.state.upcomingAlarms(now, limit: 60))
        Alert(alarm.at, name, switch (alarm.next) {
          null => ko ? '타이머가 끝났습니다' : 'Timer finished',
          TimerPhase.focus =>
            ko ? '휴식 끝. 다시 집중할 시간' : 'Break over. Back to focus',
          _ => ko ? '집중 끝. 휴식 시간' : 'Focus done. Time for a break',
        }),
    ];
  }
}
