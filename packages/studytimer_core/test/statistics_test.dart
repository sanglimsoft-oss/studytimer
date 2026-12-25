import 'package:studytimer_core/studytimer_core.dart';
import 'package:test/test.dart';

const zone = DayCalendar.fixed(Duration(hours: 9));

/// A session given in wall clock time of [zone].
Session session(String id, String subject, int day, int hour, int minutes) {
  final start = DateTime.utc(2026, 3, day, hour - 9);
  return Session(
    id: id,
    subjectId: subject,
    start: start,
    end: start.add(Duration(minutes: minutes)),
  );
}

CalendarDate march(int day) => CalendarDate(2026, 3, day);

void main() {
  const hour = Duration(hours: 1);
  final stats = Statistics([
    session('a', 'math', 1, 23, 150), // 60 min on the 1st, 90 on the 2nd
    session('b', 'art', 2, 10, 30),
    session('c', 'math', 3, 10, 60),
    session('d', 'math', 5, 10, 60),
    session('e', 'math', 31, 23, 120), // the second hour is in April
  ], calendar: zone);

  test('splits sessions at midnight', () {
    expect(stats.day(march(1)).total, hour);
    final second = stats.day(march(2));
    expect(second.total, const Duration(minutes: 120));
    expect(second.bySubject, {
      'math': const Duration(minutes: 90),
      'art': const Duration(minutes: 30),
    });
    expect(stats.month(2026, 4).total, hour);
  });

  test('weeks begin on the chosen day', () {
    // 2026-03-01 is a Sunday.
    final monday = stats.week(march(2));
    expect((monday.from, monday.to), (march(2), march(8)));
    expect(monday.total, hour * 4);
    final sunday = stats.week(march(2), weekStart: DateTime.sunday);
    expect((sunday.from, sunday.to), (march(1), march(7)));
    expect(sunday.total, hour * 5);
  });

  test('months cover every date', () {
    final month = stats.month(2026, 3);
    expect(month.to, march(31));
    expect(month.total, hour * 6);
    expect(month.byDate.length, 5);
  });

  test('goal ratio and streaks', () {
    expect(stats.goalRatio(march(2), hour), 2.0);
    expect(stats.goalRatio(march(4), hour), 0);
    expect(stats.currentStreak(march(3), hour), 3);
    expect(stats.currentStreak(march(4), hour), 3);
    expect(stats.currentStreak(march(7), hour), 0);
    expect(stats.longestStreak(hour), 3);
    expect(stats.longestStreak(hour * 5), 0);
  });

  test('rejects invalid arguments', () {
    expect(() => stats.goalRatio(march(1), Duration.zero), throwsArgumentError);
    expect(() => stats.week(march(1), weekStart: 0), throwsRangeError);
    expect(() => stats.month(2026, 13), throwsRangeError);
    expect(() => stats.range(march(2), march(1)), throwsArgumentError);
  });
}
