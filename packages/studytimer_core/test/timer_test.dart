import 'dart:convert';

import 'package:studytimer_core/studytimer_core.dart';
import 'package:test/test.dart';

Duration m(int minutes) => Duration(minutes: minutes);
DateTime at(int minutes) => DateTime.utc(2026, 3, 1, 9).add(m(minutes));

void main() {
  final plan = TimerPlan.intervals(focus: m(25), shortBreak: m(5), rounds: 2);

  test('elapsed time leaves out pauses', () {
    var timer = TimerState.idle(const TimerPlan.countUp()).start(at(0));
    timer = timer.pause(at(10));
    expect(timer.elapsed(at(100)), m(10));
    timer = timer.resume(at(15));
    expect(timer.elapsed(at(20)), m(15));
    expect(timer.pausedTotal, m(5));
    expect(timer.remaining(at(20)), isNull);
    expect(timer.stop(at(30)).elapsed(at(999)), m(25));
  });

  test('countdown stops at its target', () {
    final timer = TimerState.idle(TimerPlan.countDown(m(30))).start(at(0));
    expect(timer.remaining(at(10)), m(20));
    expect(timer.nextBoundary(at(10)), at(30));
    expect(timer.elapsed(at(90)), m(30));
    expect(timer.isFinished(at(90)), isTrue);
    expect(timer.upcomingAlarms(at(90)), isEmpty);
    expect(timer.focusRanges(at(90)), [TimeRange(at(0), at(30))]);
  });

  test('alarms shift by the paused time', () {
    final timer = TimerState.idle(
      plan,
    ).start(at(0)).pause(at(10)).resume(at(17));
    expect(timer.upcomingAlarms(at(17)), [
      TimerAlarm(
        at: at(32),
        ended: TimerPhase.focus,
        next: TimerPhase.shortBreak,
      ),
      TimerAlarm(
        at: at(37),
        ended: TimerPhase.shortBreak,
        next: TimerPhase.focus,
      ),
      TimerAlarm(at: at(62), ended: TimerPhase.focus),
    ]);
    expect(timer.upcomingAlarms(at(33), limit: 1).single.at, at(37));
    expect(timer.pause(at(20)).upcomingAlarms(at(20)), isEmpty);
  });

  test('focus ranges skip pauses and breaks', () {
    final timer = TimerState.idle(
      plan,
    ).start(at(0)).pause(at(10)).resume(at(17));
    expect(timer.focusRanges(at(200)), [
      TimeRange(at(0), at(10)),
      TimeRange(at(17), at(32)),
      TimeRange(at(37), at(62)),
    ]);
  });

  test('a restored state keeps counting', () {
    final saved = TimerState.idle(
      plan,
    ).start(at(0)).pause(at(10)).resume(at(12));
    final restored = TimerState.fromJson(
      jsonDecode(jsonEncode(saved.toJson())),
    );
    expect(restored.elapsed(at(34)), m(32));
    expect(restored.position(at(34))!.index, 2);
    expect(restored.toJson(), saved.toJson());
  });

  test('a clock set back never gives negative time', () {
    final timer = TimerState.idle(plan).start(at(10));
    expect(timer.elapsed(at(0)), Duration.zero);
    final resumed = timer.pause(at(0)).resume(at(0));
    expect(resumed.pausedTotal, Duration.zero);
  });

  test('rejects invalid transitions and broken input', () {
    final idle = TimerState.idle(plan);
    expect(() => idle.pause(at(0)), throwsStateError);
    expect(() => idle.stop(at(0)), throwsStateError);
    expect(() => idle.start(at(0)).start(at(1)), throwsStateError);
    final json = idle.start(at(0)).toJson();
    for (final broken in <Object?>[
      null,
      {...json, 'status': 'paused'},
      {...json, 'startedAt': '2026-02-30T00:00:00.000Z'},
      {...json, 'startedAt': '2026-03-01T00:00:00'},
      {
        ...json,
        'pauses': [1],
      },
    ]) {
      expect(() => TimerState.fromJson(broken), throwsFormatException);
    }
  });
}
