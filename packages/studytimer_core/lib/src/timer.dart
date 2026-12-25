import 'json.dart';
import 'plan.dart';

/// The life cycle of a timer.
enum TimerStatus {
  /// Not started.
  idle,

  /// Counting.
  running,

  /// Held, and can be resumed.
  paused,

  /// Ended by the user.
  stopped,
}

/// A wall clock range, used for pauses and focus time.
final class TimeRange {
  /// Creates a range from [start] to [end].
  TimeRange(DateTime start, DateTime end)
      : start = start.toUtc(),
        end = end.toUtc() {
    if (end.isBefore(start)) throw ArgumentError.value(end, 'end');
  }

  /// Start, in UTC.
  final DateTime start;

  /// End, in UTC.
  final DateTime end;

  /// Length of the range.
  Duration get duration => end.difference(start);

  @override
  bool operator ==(Object other) =>
      other is TimeRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => '$start/$end';
}

/// A future moment at which the app should notify the user.
final class TimerAlarm {
  /// Creates an alarm.
  const TimerAlarm({required this.at, required this.ended, this.next});

  /// When to notify, in UTC.
  final DateTime at;

  /// The segment that ends then.
  final TimerPhase ended;

  /// The segment that starts then, or `null` when the timer is finished.
  final TimerPhase? next;

  @override
  bool operator ==(Object other) =>
      other is TimerAlarm &&
      other.at == at &&
      other.ended == ended &&
      other.next == next;

  @override
  int get hashCode => Object.hash(at, ended, next);

  @override
  String toString() => 'TimerAlarm($at, ${ended.name} -> ${next?.name})';
}

/// An immutable timer that derives elapsed time from timestamps.
///
/// Nothing ticks: save [toJson] after each change and the timer is still
/// correct when it is loaded again, however long the app was gone.
final class TimerState {
  TimerState._(
    this.plan,
    this.status,
    this.startedAt,
    this.frozenAt,
    List<TimeRange> pauses,
  ) : pauses = List.unmodifiable(pauses);

  /// A timer that has not been started.
  TimerState.idle(TimerPlan plan)
      : this._(plan, TimerStatus.idle, null, null, const []);

  /// Reads a state written by [toJson].
  factory TimerState.fromJson(Object? json) {
    final map = readObject(json);
    final plan = TimerPlan.fromJson(map['plan']);
    final status = TimerStatus.values.asNameMap()[map['status']];
    if (status == null) {
      throw FormatException('Unknown status: ${map['status']}');
    }
    DateTime? time(String key) => map[key] == null ? null : readTime(map[key]);
    final startedAt = time('startedAt');
    final frozenAt = time('frozenAt');
    final pauses = [
      for (final item in read<List<Object?>>(map, 'pauses'))
        if (item case [final start, final end])
          decode(() => TimeRange(readTime(start), readTime(end)))
        else
          throw const FormatException('Invalid pause'),
    ];

    final started = status != TimerStatus.idle;
    final frozen =
        status == TimerStatus.paused || status == TimerStatus.stopped;
    var valid = started == (startedAt != null) &&
        frozen == (frozenAt != null) &&
        (started || pauses.isEmpty);
    var last = startedAt;
    for (final pause in pauses) {
      valid = valid && last != null && !pause.start.isBefore(last);
      last = pause.end;
    }
    if (frozenAt != null && last != null) {
      valid = valid && !frozenAt.isBefore(last);
    }
    if (!valid) throw const FormatException('Inconsistent timer state');
    return TimerState._(plan, status, startedAt, frozenAt, pauses);
  }

  /// The settings.
  final TimerPlan plan;

  /// Where the timer is in its life cycle.
  final TimerStatus status;

  /// When the timer was started, in UTC.
  final DateTime? startedAt;

  /// When the timer was paused or stopped, in UTC.
  final DateTime? frozenAt;

  /// Completed pauses, oldest first.
  final List<TimeRange> pauses;

  /// Total length of the completed pauses.
  Duration get pausedTotal =>
      pauses.fold(Duration.zero, (sum, pause) => sum + pause.duration);

  /// Starts an idle timer.
  TimerState start(DateTime now) {
    _require(status == TimerStatus.idle, 'start');
    return TimerState._(
      plan,
      TimerStatus.running,
      now.toUtc(),
      null,
      const [],
    );
  }

  /// Holds a running timer.
  TimerState pause(DateTime now) {
    _require(status == TimerStatus.running, 'pause');
    return TimerState._(
      plan,
      TimerStatus.paused,
      startedAt,
      _notBefore(now, _lastResume),
      pauses,
    );
  }

  /// Continues a paused timer.
  TimerState resume(DateTime now) {
    _require(status == TimerStatus.paused, 'resume');
    final pause = TimeRange(frozenAt!, _notBefore(now, frozenAt!));
    return TimerState._(plan, TimerStatus.running, startedAt, null, [
      ...pauses,
      pause,
    ]);
  }

  /// Ends a running or paused timer.
  TimerState stop(DateTime now) {
    _require(
      status == TimerStatus.running || status == TimerStatus.paused,
      'stop',
    );
    return TimerState._(
      plan,
      TimerStatus.stopped,
      startedAt,
      frozenAt ?? _notBefore(now, _lastResume),
      pauses,
    );
  }

  /// An idle timer with the same plan.
  TimerState reset() => TimerState.idle(plan);

  /// Time counted so far, never negative nor beyond the plan's length.
  Duration elapsed(DateTime now) {
    final start = startedAt;
    if (start == null) return Duration.zero;
    final value = (frozenAt ?? now.toUtc()).difference(start) - pausedTotal;
    final total = plan.totalDuration;
    if (value.isNegative) return Duration.zero;
    return total != null && value > total ? total : value;
  }

  /// Time left, or `null` for a timer without an end.
  Duration? remaining(DateTime now) {
    final total = plan.totalDuration;
    return total == null ? null : total - elapsed(now);
  }

  /// Whether the plan has run to its end.
  bool isFinished(DateTime now) => remaining(now) == Duration.zero;

  /// The current segment of an interval timer, or `null` once finished.
  IntervalPosition? position(DateTime now) => plan.positionAt(elapsed(now));

  /// When the current segment (or countdown) ends.
  ///
  /// `null` unless the timer is running toward an end.
  DateTime? nextBoundary(DateTime now) =>
      upcomingAlarms(now, limit: 1).firstOrNull?.at;

  /// Up to [limit] alarms after [now], for scheduling notifications.
  ///
  /// Empty unless running; call again after every pause or resume.
  List<TimerAlarm> upcomingAlarms(DateTime now, {int limit = 64}) {
    RangeError.checkNotNegative(limit, 'limit');
    final total = plan.totalDuration;
    if (status != TimerStatus.running || isFinished(now) || limit == 0) {
      return const [];
    }
    final origin = startedAt!.add(pausedTotal);
    if (plan.mode != TimerMode.intervals) {
      return total == null
          ? const []
          : [TimerAlarm(at: origin.add(total), ended: TimerPhase.focus)];
    }
    final alarms = <TimerAlarm>[];
    var index = position(now)!.index;
    while (alarms.length < limit) {
      final segment = plan.segmentAt(index);
      final last = total != null && segment.end >= total;
      alarms.add(
        TimerAlarm(
          at: origin.add(segment.end),
          ended: segment.phase,
          next: last ? null : plan.segmentAt(index + 1).phase,
        ),
      );
      if (last) break;
      index++;
    }
    return alarms;
  }

  /// Wall clock ranges of study time, without pauses and breaks.
  ///
  /// Each range can be saved as one session.
  List<TimeRange> focusRanges(DateTime now) {
    final start = startedAt;
    if (start == null) return const [];
    final ranges = <TimeRange>[];
    final total = plan.totalDuration;
    var offset = Duration.zero;
    var from = start;

    void addRun(DateTime to) {
      var length = to.difference(from);
      if (length.isNegative) return;
      var end = offset + length;
      if (total != null && end > total) end = total;
      var cursor = offset;
      while (cursor < end) {
        final segment =
            plan.mode == TimerMode.intervals ? plan.positionAt(cursor)! : null;
        final stop = segment == null || segment.end > end ? end : segment.end;
        if (segment == null || segment.phase == TimerPhase.focus) {
          ranges.add(
            TimeRange(from.add(cursor - offset), from.add(stop - offset)),
          );
        }
        cursor = stop;
      }
      offset += length;
    }

    for (final pause in pauses) {
      addRun(pause.start);
      from = pause.end;
    }
    addRun(frozenAt ?? now.toUtc());
    return ranges;
  }

  /// The JSON form of this state.
  Map<String, Object?> toJson() => {
        'version': 1,
        'plan': plan.toJson(),
        'status': status.name,
        'startedAt': startedAt?.toIso8601String(),
        'frozenAt': frozenAt?.toIso8601String(),
        'pauses': [
          for (final pause in pauses)
            [pause.start.toIso8601String(), pause.end.toIso8601String()],
        ],
      };

  DateTime get _lastResume => pauses.isEmpty ? startedAt! : pauses.last.end;

  // The device clock can be set back while the app runs.
  static DateTime _notBefore(DateTime time, DateTime floor) =>
      time.isBefore(floor) ? floor : time.toUtc();

  void _require(bool allowed, String action) {
    if (!allowed) throw StateError('Cannot $action a ${status.name} timer');
  }
}
