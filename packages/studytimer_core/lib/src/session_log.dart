import 'json.dart';
import 'session.dart';

/// An immutable list of sessions with unique ids, ordered by start time.
final class SessionLog {
  /// Creates a log from [sessions]; existing overlaps are accepted.
  SessionLog([Iterable<Session> sessions = const []])
      : sessions = List.unmodifiable(
          sessions.toList()
            ..sort((a, b) {
              final byStart = a.start.compareTo(b.start);
              return byStart != 0 ? byStart : a.id.compareTo(b.id);
            }),
        ) {
    final ids = <String>{};
    for (final session in this.sessions) {
      if (!ids.add(session.id)) {
        throw ArgumentError.value(session.id, 'id', 'duplicate session id');
      }
    }
  }

  /// Reads a log written by [toJson].
  factory SessionLog.fromJson(Object? json) {
    final list = read<List<Object?>>(readObject(json), 'sessions');
    return decode(() => SessionLog(list.map(Session.fromJson)));
  }

  /// The sessions, earliest first.
  final List<Session> sessions;

  /// Other sessions that share time with [candidate], ignoring its own id.
  List<Session> overlapping(Session candidate) => [
        for (final session in sessions)
          if (session.id != candidate.id && session.overlaps(candidate))
            session,
      ];

  /// Every pair of sessions that share time.
  List<(Session, Session)> overlaps() {
    final pairs = <(Session, Session)>[];
    for (var i = 0; i < sessions.length; i++) {
      for (var j = i + 1; j < sessions.length; j++) {
        if (!sessions[j].start.isBefore(sessions[i].end)) break;
        pairs.add((sessions[i], sessions[j]));
      }
    }
    return pairs;
  }

  /// A log that also holds [session].
  ///
  /// Throws a [StateError] on overlap unless [allowOverlap] is set.
  SessionLog add(Session session, {bool allowOverlap = false}) {
    _checkOverlap(session, allowOverlap);
    return SessionLog([...sessions, session]);
  }

  /// A log in which the session with the same id is replaced by [session].
  ///
  /// Throws an [ArgumentError] for an unknown id and a [StateError] on
  /// overlap unless [allowOverlap] is set.
  SessionLog update(Session session, {bool allowOverlap = false}) {
    _checkKnown(session.id);
    _checkOverlap(session, allowOverlap);
    return SessionLog([
      for (final old in sessions) old.id == session.id ? session : old,
    ]);
  }

  /// A log without the session [id]; throws an [ArgumentError] if unknown.
  SessionLog remove(String id) {
    _checkKnown(id);
    return SessionLog(sessions.where((session) => session.id != id));
  }

  /// The JSON form of this log.
  Map<String, Object?> toJson() => {
        'version': 1,
        'sessions': [for (final session in sessions) session.toJson()],
      };

  void _checkKnown(String id) {
    if (!sessions.any((session) => session.id == id)) {
      throw ArgumentError.value(id, 'id', 'unknown session id');
    }
  }

  void _checkOverlap(Session session, bool allowOverlap) {
    if (!allowOverlap && overlapping(session).isNotEmpty) {
      throw StateError('Session ${session.id} overlaps another session');
    }
  }
}
