import 'package:studytimer_core/studytimer_core.dart';
import 'package:test/test.dart';

Duration m(int minutes) => Duration(minutes: minutes);

void main() {
  final plan = TimerPlan.intervals(
    focus: m(25),
    shortBreak: m(5),
    longBreak: m(15),
    longBreakEvery: 2,
    rounds: 3,
  );

  test('segments follow focus and break order', () {
    // 0-25 focus, 25-30 short, 30-55 focus, 55-70 long, 70-95 focus.
    expect(plan.totalDuration, m(95));
    expect(plan.positionAt(m(0))!.phase, TimerPhase.focus);
    expect(plan.positionAt(m(25))!.phase, TimerPhase.shortBreak);
    final long = plan.positionAt(m(60))!;
    expect(long.phase, TimerPhase.longBreak);
    expect(
        (long.index, long.round, long.start, long.end), (3, 2, m(55), m(70)));
    expect(plan.positionAt(m(95)), isNull);
  });

  test('endless plan jumps over whole cycles', () {
    final endless = TimerPlan.intervals(focus: m(50), shortBreak: m(10));
    expect(endless.totalDuration, isNull);
    final position = endless.positionAt(m(60 * 100 + 55))!;
    expect(position.index, 201);
    expect(position.phase, TimerPhase.shortBreak);
    expect(position.end, m(60 * 101));
  });

  test('rejects invalid settings', () {
    expect(() => TimerPlan.countDown(Duration.zero), throwsArgumentError);
    expect(
      () => TimerPlan.intervals(focus: m(1), shortBreak: m(1), longBreak: m(2)),
      throwsArgumentError,
    );
    expect(
      () => TimerPlan.intervals(focus: m(1), shortBreak: m(1), rounds: 0),
      throwsRangeError,
    );
    expect(() => const TimerPlan.countUp().positionAt(m(1)), throwsStateError);
  });

  test('round trips through JSON', () {
    for (final each in [
      plan,
      const TimerPlan.countUp(),
      TimerPlan.countDown(m(10)),
    ]) {
      expect(TimerPlan.fromJson(each.toJson()), each);
    }
    expect(
      () => TimerPlan.fromJson({'version': 1, 'mode': 'x'}),
      throwsFormatException,
    );
    expect(
      () =>
          TimerPlan.fromJson({'version': 1, 'mode': 'countDown', 'target': 0}),
      throwsFormatException,
    );
    expect(
      () => TimerPlan.fromJson({'version': 2, 'mode': 'countUp'}),
      throwsFormatException,
    );
  });
}
