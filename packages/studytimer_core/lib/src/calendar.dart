/// A day on the calendar, without a time of day or a time zone.
final class CalendarDate implements Comparable<CalendarDate> {
  /// Creates a date; out-of-range values roll over as in [DateTime].
  factory CalendarDate(int year, int month, int day) {
    final date = DateTime.utc(year, month, day);
    return CalendarDate._(date.year, date.month, date.day);
  }

  const CalendarDate._(this.year, this.month, this.day);

  /// The year.
  final int year;

  /// The month, 1 to 12.
  final int month;

  /// The day of the month, starting at 1.
  final int day;

  /// The weekday, from [DateTime.monday] to [DateTime.sunday].
  int get weekday => DateTime.utc(year, month, day).weekday;

  /// The date [days] after this one (before it when negative).
  CalendarDate addDays(int days) => CalendarDate(year, month, day + days);

  @override
  int compareTo(CalendarDate other) => year != other.year
      ? year - other.year
      : month != other.month
          ? month - other.month
          : day - other.day;

  @override
  bool operator ==(Object other) =>
      other is CalendarDate && compareTo(other) == 0;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';
}

/// Maps instants to the wall clock of one time zone.
final class DayCalendar {
  /// The time zone of the device, including its daylight saving rules.
  const DayCalendar.local() : offset = null;

  /// A zone that is always [offset] ahead of UTC.
  const DayCalendar.fixed(Duration this.offset);

  /// The fixed UTC offset, or `null` for the device time zone.
  final Duration? offset;

  /// The wall clock reading at [instant]; only its fields are meaningful.
  DateTime wallTime(DateTime instant) {
    final fixed = offset;
    return fixed == null ? instant.toLocal() : instant.toUtc().add(fixed);
  }

  /// The date shown on the wall at [instant].
  CalendarDate dateOf(DateTime instant) {
    final wall = wallTime(instant);
    return CalendarDate(wall.year, wall.month, wall.day);
  }

  /// The instant at which [date] begins.
  DateTime startOfDay(CalendarDate date) {
    final fixed = offset;
    return fixed == null
        ? DateTime(date.year, date.month, date.day).toUtc()
        : DateTime.utc(date.year, date.month, date.day).subtract(fixed);
  }
}
