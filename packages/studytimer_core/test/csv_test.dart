import 'package:studytimer_core/studytimer_core.dart';
import 'package:test/test.dart';

void main() {
  test('quotes separators, quotes and line breaks', () {
    expect(csvCell('plain'), 'plain');
    expect(csvCell('a,b'), '"a,b"');
    expect(csvCell('say "hi"'), '"say ""hi"""');
    expect(csvCell('two\nlines'), '"two\nlines"');
  });

  test('disarms formulas', () {
    expect(csvCell('=1+1'), "'=1+1");
    expect(csvCell('+1'), "'+1");
    expect(csvCell('-1'), "'-1");
    expect(csvCell('@cmd'), "'@cmd");
    expect(csvCell('  =A1'), "'  =A1");
    expect(csvCell('\tx'), "'\tx");
    expect(csvCell('=HYPERLINK("u","v")'), '"\'=HYPERLINK(""u"",""v"")"');
  });

  test('writes rows in wall clock time', () {
    final csv = sessionsToCsv(
      [
        Session(
          id: 'a',
          subjectId: 'math',
          start: DateTime.utc(2026, 3, 1, 14, 30),
          end: DateTime.utc(2026, 3, 1, 15, 30, 5),
          memo: 'p. 1, 2',
        ),
      ],
      subjects: [Subject(id: 'math', name: 'Math', color: 0)],
      calendar: const DayCalendar.fixed(Duration(hours: 9)),
    );
    expect(
      csv,
      'date,start,end,duration_seconds,subject,memo\r\n'
      '2026-03-01,2026-03-01 23:30:00,2026-03-02 00:30:05,3605,Math,'
      '"p. 1, 2"\r\n',
    );
  });

  test('can start with a byte order mark', () {
    final csv = sessionsToCsv([], subjects: [], byteOrderMark: true);
    expect(csv.startsWith('\u{FEFF}date,'), isTrue);
  });
}
