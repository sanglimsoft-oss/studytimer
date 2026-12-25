import 'json.dart';

/// One uninterrupted stretch of study.
final class Session {
  /// Creates a session; [end] must be after [start].
  Session({
    required this.id,
    required this.subjectId,
    required DateTime start,
    required DateTime end,
    this.memo = '',
  })  : start = start.toUtc(),
        end = end.toUtc() {
    if (id.isEmpty) throw ArgumentError.value(id, 'id');
    if (subjectId.isEmpty) {
      throw ArgumentError.value(subjectId, 'subjectId');
    }
    if (!end.isAfter(start)) {
      throw ArgumentError.value(end, 'end', 'must be after start');
    }
  }

  /// Reads a session written by [toJson].
  factory Session.fromJson(Object? json) {
    final map = readObject(json);
    return decode(
      () => Session(
        id: read<String>(map, 'id'),
        subjectId: read<String>(map, 'subjectId'),
        start: readTime(map['start']),
        end: readTime(map['end']),
        memo: read<String>(map, 'memo'),
      ),
    );
  }

  /// Stable identifier chosen by the caller.
  final String id;

  /// The [id] of the subject studied.
  final String subjectId;

  /// When the session began, in UTC.
  final DateTime start;

  /// When the session ended, in UTC.
  final DateTime end;

  /// Free text note.
  final String memo;

  /// Time between [start] and [end].
  Duration get duration => end.difference(start);

  /// Whether the two sessions share any time; touching ends do not count.
  bool overlaps(Session other) =>
      start.isBefore(other.end) && other.start.isBefore(end);

  /// A copy with the given fields replaced.
  Session copyWith({
    String? subjectId,
    DateTime? start,
    DateTime? end,
    String? memo,
  }) =>
      Session(
        id: id,
        subjectId: subjectId ?? this.subjectId,
        start: start ?? this.start,
        end: end ?? this.end,
        memo: memo ?? this.memo,
      );

  /// The JSON form of this session.
  Map<String, Object?> toJson() => {
        'version': 1,
        'id': id,
        'subjectId': subjectId,
        'start': start.toIso8601String(),
        'end': end.toIso8601String(),
        'memo': memo,
      };

  @override
  bool operator ==(Object other) =>
      other is Session &&
      other.id == id &&
      other.subjectId == subjectId &&
      other.start == start &&
      other.end == end &&
      other.memo == memo;

  @override
  int get hashCode => Object.hash(id, subjectId, start, end, memo);
}
