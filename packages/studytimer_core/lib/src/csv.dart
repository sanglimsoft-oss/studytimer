import 'calendar.dart';
import 'session.dart';
import 'subject.dart';

const _formulaStarts = ['=', '+', '-', '@', '＝', '＋', '－', '＠'];

/// Quotes one CSV cell as in RFC 4180.
///
/// Text that a spreadsheet would read as a formula gets a leading `'`.
String csvCell(String value) {
  final head = value.trimLeft();
  final risky = value.startsWith('\t') ||
      value.startsWith('\r') ||
      _formulaStarts.any(head.startsWith);
  final safe = risky ? "'$value" : value;
  return safe.contains(RegExp('[",\r\n]'))
      ? '"${safe.replaceAll('"', '""')}"'
      : safe;
}

/// Writes sessions as CSV with a header row and CRLF line ends.
///
/// Times are wall clock times of [calendar]. A session stays on one row, dated
/// by its start. Unknown subject ids are written as they are. Add a byte order
/// mark with [byteOrderMark] for spreadsheets that need it to detect UTF-8.
String sessionsToCsv(
  Iterable<Session> sessions, {
  required Iterable<Subject> subjects,
  DayCalendar calendar = const DayCalendar.local(),
  bool byteOrderMark = false,
}) {
  final names = {for (final subject in subjects) subject.id: subject.name};
  String two(int value) => value.toString().padLeft(2, '0');
  String stamp(DateTime instant) {
    final wall = calendar.wallTime(instant);
    return '${calendar.dateOf(instant)} '
        '${two(wall.hour)}:${two(wall.minute)}:${two(wall.second)}';
  }

  final out = StringBuffer(byteOrderMark ? '\u{FEFF}' : '')
    ..write('date,start,end,duration_seconds,subject,memo\r\n');
  for (final session in sessions) {
    final cells = [
      calendar.dateOf(session.start).toString(),
      stamp(session.start),
      stamp(session.end),
      session.duration.inSeconds.toString(),
      names[session.subjectId] ?? session.subjectId,
      session.memo,
    ];
    out.write('${cells.map(csvCell).join(',')}\r\n');
  }
  return out.toString();
}
