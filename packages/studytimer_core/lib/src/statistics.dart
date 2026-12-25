import 'calendar.dart';
import 'session.dart';

/// Study time of one period, split by date and subject.
final class StudyStats {
  StudyStats._(this.from, this.to, this.bySubject, this.byDate);

  /// First date of the period.
  final CalendarDate from;

  /// Last date of the period (included).
  final CalendarDate to;

  /// Time per subject id.
  final Map<String, Duration> bySubject;

  /// Time per date; dates without study are absent.
  final Map<CalendarDate, Duration> byDate;

  /// Time over the whole period.
  Duration get total =>
      byDate.values.fold(Duration.zero, (sum, value) => sum + value);
}

/// Statistics over sessions, with dates taken from [calendar].
///
/// A session that crosses midnight is divided between the dates. Overlapping
/// sessions are each counted in full.
final class Statistics {
  /// Indexes [sessions] by date.
  Statistics(
    Iterable<Session> sessions, {
    this.calendar = const DayCalendar.local(),
  }) {
    for (final session in sessions) {
      var cursor = session.start;
      while (cursor.isBefore(session.end)) {
        final date = calendar.dateOf(cursor);
        var next = calendar.startOfDay(date.addDays(1));
        // Some zones skip midnight; never let the cursor stall.
        if (!next.isAfter(cursor)) next = cursor.add(const Duration(hours: 1));
        final end = next.isBefore(session.end) ? next : session.end;
        final subjects = _days.putIfAbsent(date, () => {});
        subjects[session.subjectId] =
            (subjects[session.subjectId] ?? Duration.zero) +
                end.difference(cursor);
        cursor = end;
      }
    }
  }

  /// The time zone used to cut days.
  final DayCalendar calendar;

  final Map<CalendarDate, Map<String, Duration>> _days = {};

  /// Totals of one date.
  StudyStats day(CalendarDate date) => range(date, date);

  /// Totals of the week containing [date], starting on [weekStart].
  StudyStats week(CalendarDate date, {int weekStart = DateTime.monday}) {
    RangeError.checkValueInInterval(weekStart, 1, 7, 'weekStart');
    final first = date.addDays(-((date.weekday - weekStart) % 7));
    return range(first, first.addDays(6));
  }

  /// Totals of a calendar month.
  StudyStats month(int year, int month) {
    RangeError.checkValueInInterval(month, 1, 12, 'month');
    return range(
      CalendarDate(year, month, 1),
      CalendarDate(year, month + 1, 0),
    );
  }

  /// Totals from [from] through [to].
  StudyStats range(CalendarDate from, CalendarDate to) {
    if (to.compareTo(from) < 0) throw ArgumentError.value(to, 'to');
    final bySubject = <String, Duration>{};
    final byDate = <CalendarDate, Duration>{};
    for (var date = from; date.compareTo(to) <= 0; date = date.addDays(1)) {
      _days[date]?.forEach((subject, time) {
        bySubject[subject] = (bySubject[subject] ?? Duration.zero) + time;
        byDate[date] = (byDate[date] ?? Duration.zero) + time;
      });
    }
    return StudyStats._(
      from,
      to,
      Map.unmodifiable(bySubject),
      Map.unmodifiable(byDate),
    );
  }

  /// Share of [goal] reached on [date]; above 1 when exceeded.
  double goalRatio(CalendarDate date, Duration goal) {
    _checkGoal(goal);
    return day(date).total.inMicroseconds / goal.inMicroseconds;
  }

  /// Consecutive days meeting [goal], ending at [today].
  ///
  /// An unfinished [today] does not break the streak kept up to yesterday.
  int currentStreak(CalendarDate today, Duration goal) {
    _checkGoal(goal);
    var date = _met(today, goal) ? today : today.addDays(-1);
    var count = 0;
    while (_met(date, goal)) {
      count++;
      date = date.addDays(-1);
    }
    return count;
  }

  /// The longest run of days meeting [goal].
  int longestStreak(Duration goal) {
    _checkGoal(goal);
    final dates = _days.keys.where((date) => _met(date, goal)).toList()..sort();
    var best = 0;
    var run = 0;
    CalendarDate? previous;
    for (final date in dates) {
      run = previous?.addDays(1) == date ? run + 1 : 1;
      if (run > best) best = run;
      previous = date;
    }
    return best;
  }

  // Sums the date directly; a streak asks this once per day of history.
  bool _met(CalendarDate date, Duration goal) {
    var total = Duration.zero;
    for (final time in _days[date]?.values ?? const <Duration>[]) {
      total += time;
    }
    return total >= goal;
  }

  static void _checkGoal(Duration goal) {
    if (goal <= Duration.zero) throw ArgumentError.value(goal, 'goal');
  }
}
