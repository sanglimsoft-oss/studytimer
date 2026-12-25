import 'package:studytimer_core/studytimer_core.dart';
import 'package:test/test.dart';

Session session(String id, int from, int to) => Session(
      id: id,
      subjectId: 'math',
      start: DateTime.utc(2026, 3, 1, from),
      end: DateTime.utc(2026, 3, 1, to),
    );

void main() {
  final log = SessionLog([session('b', 11, 12), session('a', 9, 10)]);

  test('keeps sessions in start order', () {
    expect(log.sessions.map((s) => s.id), ['a', 'b']);
  });

  test('touching sessions do not overlap', () {
    expect(log.add(session('c', 10, 11)).overlaps(), isEmpty);
  });

  test('checks overlap on add and update', () {
    expect(() => log.add(session('c', 9, 11)), throwsStateError);
    final forced = log.add(session('c', 9, 12), allowOverlap: true);
    expect(forced.overlaps().map((p) => '${p.$1.id}${p.$2.id}'), ['ac', 'cb']);
    final moved = log.update(log.sessions.first.copyWith(memo: 'ch. 3'));
    expect(moved.sessions.first.memo, 'ch. 3');
    expect(() => log.update(session('a', 9, 12)), throwsStateError);
    expect(() => log.update(session('z', 1, 2)), throwsArgumentError);
    expect(log.remove('a').sessions.single.id, 'b');
    expect(() => log.remove('z'), throwsArgumentError);
  });

  test('rejects invalid values', () {
    expect(() => session('a', 10, 10), throwsArgumentError);
    expect(() => SessionLog([...log.sessions, ...log.sessions]),
        throwsArgumentError);
    expect(() => Subject(id: 'x', name: ' ', color: 0), throwsArgumentError);
    expect(() => Subject(id: 'x', name: 'x', color: -1), throwsRangeError);
  });

  test('round trips through JSON and ignores unknown fields', () {
    final subject = Subject(id: 'math', name: 'Math', color: 0xFF3366CC);
    final archived = subject.copyWith(archived: true);
    expect(Subject.fromJson({...archived.toJson(), 'extra': 1}), archived);
    expect(SessionLog.fromJson(log.toJson()).sessions, log.sessions);
    final json = log.sessions.first.toJson();
    expect(
      () => Session.fromJson({...json, 'end': json['start']}),
      throwsFormatException,
    );
    expect(
      () => Session.fromJson({...json, 'memo': 3}),
      throwsFormatException,
    );
    expect(
      () => SessionLog.fromJson({'version': 1, 'sessions': 'no'}),
      throwsFormatException,
    );
  });
}
