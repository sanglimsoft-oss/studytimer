import 'json.dart';

/// How a timer counts.
enum TimerMode {
  /// Counts up with no end.
  countUp,

  /// Counts down to a fixed length.
  countDown,

  /// Alternates focus and break segments.
  intervals,
}

/// The kind of a segment in an interval timer.
enum TimerPhase {
  /// Study time.
  focus,

  /// A regular break.
  shortBreak,

  /// The longer break after several focus rounds.
  longBreak,
}

/// Where an interval timer stands at some elapsed time.
final class IntervalPosition {
  /// Creates a position.
  const IntervalPosition({
    required this.index,
    required this.phase,
    required this.start,
    required this.end,
  });

  /// Zero-based segment number, counting focus and break segments.
  final int index;

  /// The kind of the segment.
  final TimerPhase phase;

  /// Elapsed time at which the segment begins.
  final Duration start;

  /// Elapsed time at which the segment ends.
  final Duration end;

  /// The focus round (from 1) that this segment is, or follows.
  int get round => index ~/ 2 + 1;
}

/// The immutable settings of a timer.
final class TimerPlan {
  const TimerPlan._(
    this.mode, {
    this.target,
    this.focus,
    this.shortBreak,
    this.longBreak,
    this.longBreakEvery,
    this.rounds,
  });

  /// A stopwatch.
  const TimerPlan.countUp() : this._(TimerMode.countUp);

  /// A countdown of length [target].
  factory TimerPlan.countDown(Duration target) {
    _positive(target, 'target');
    return TimerPlan._(TimerMode.countDown, target: target);
  }

  /// Focus and break segments in turn.
  ///
  /// With [longBreak], every [longBreakEvery]th break is a long one. With
  /// [rounds], the timer ends after that many focus segments; without it the
  /// timer repeats until stopped.
  factory TimerPlan.intervals({
    required Duration focus,
    required Duration shortBreak,
    Duration? longBreak,
    int? longBreakEvery,
    int? rounds,
  }) {
    _positive(focus, 'focus');
    _positive(shortBreak, 'shortBreak');
    if (longBreak != null) _positive(longBreak, 'longBreak');
    if ((longBreak == null) != (longBreakEvery == null)) {
      throw ArgumentError('longBreak and longBreakEvery go together');
    }
    if (longBreakEvery != null) {
      RangeError.checkValueInInterval(longBreakEvery, 1, 100);
    }
    if (rounds != null) RangeError.checkValueInInterval(rounds, 1, 1000);
    return TimerPlan._(
      TimerMode.intervals,
      focus: focus,
      shortBreak: shortBreak,
      longBreak: longBreak,
      longBreakEvery: longBreakEvery,
      rounds: rounds,
    );
  }

  /// Reads a plan written by [toJson].
  factory TimerPlan.fromJson(Object? json) {
    final map = readObject(json);
    Duration? optional(String key) =>
        map[key] == null ? null : Duration(microseconds: read<int>(map, key));
    Duration required(String key) =>
        Duration(microseconds: read<int>(map, key));
    return decode(
      () => switch (map['mode']) {
        'countUp' => const TimerPlan.countUp(),
        'countDown' => TimerPlan.countDown(required('target')),
        'intervals' => TimerPlan.intervals(
            focus: required('focus'),
            shortBreak: required('shortBreak'),
            longBreak: optional('longBreak'),
            longBreakEvery: read<int?>(map, 'longBreakEvery'),
            rounds: read<int?>(map, 'rounds'),
          ),
        _ => throw FormatException('Unknown mode: ${map['mode']}'),
      },
    );
  }

  /// How the timer counts.
  final TimerMode mode;

  /// Countdown length.
  final Duration? target;

  /// Focus segment length.
  final Duration? focus;

  /// Regular break length.
  final Duration? shortBreak;

  /// Long break length.
  final Duration? longBreak;

  /// Number of focus rounds between long breaks.
  final int? longBreakEvery;

  /// Total focus rounds, or `null` to repeat without end.
  final int? rounds;

  /// Full length of the timer, or `null` when it has no end.
  Duration? get totalDuration {
    if (mode == TimerMode.countDown) return target;
    final count = rounds;
    if (mode != TimerMode.intervals || count == null) return null;
    // The last round is not followed by a break.
    return segmentAt(2 * count - 2).end;
  }

  /// The segment number [index] of an interval plan, ignoring [rounds].
  IntervalPosition segmentAt(int index) {
    _checkIntervals();
    RangeError.checkNotNegative(index, 'index');
    final perCycle = 2 * (longBreakEvery ?? 1);
    var start = _cycleLength * (index ~/ perCycle);
    for (var i = 0; i < index % perCycle; i++) {
      start += _lengthOf(i);
    }
    return IntervalPosition(
      index: index,
      phase: _phaseOf(index),
      start: start,
      end: start + _lengthOf(index),
    );
  }

  /// The segment running at [elapsed], or `null` once the plan has ended.
  ///
  /// A boundary belongs to the segment that starts there.
  IntervalPosition? positionAt(Duration elapsed) {
    _checkIntervals();
    final total = totalDuration;
    if (total != null && elapsed >= total) return null;
    final time = elapsed.isNegative ? Duration.zero : elapsed;
    final cycle = _cycleLength;
    final cycles = time.inMicroseconds ~/ cycle.inMicroseconds;
    var index = cycles * 2 * (longBreakEvery ?? 1);
    var end = cycle * cycles + _lengthOf(index);
    while (time >= end) {
      index++;
      end += _lengthOf(index);
    }
    return IntervalPosition(
      index: index,
      phase: _phaseOf(index),
      start: end - _lengthOf(index),
      end: end,
    );
  }

  /// The JSON form of this plan.
  Map<String, Object?> toJson() => {
        'version': 1,
        'mode': mode.name,
        'target': target?.inMicroseconds,
        'focus': focus?.inMicroseconds,
        'shortBreak': shortBreak?.inMicroseconds,
        'longBreak': longBreak?.inMicroseconds,
        'longBreakEvery': longBreakEvery,
        'rounds': rounds,
      };

  @override
  bool operator ==(Object other) =>
      other is TimerPlan &&
      other.mode == mode &&
      other.target == target &&
      other.focus == focus &&
      other.shortBreak == shortBreak &&
      other.longBreak == longBreak &&
      other.longBreakEvery == longBreakEvery &&
      other.rounds == rounds;

  @override
  int get hashCode => Object.hash(
        mode,
        target,
        focus,
        shortBreak,
        longBreak,
        longBreakEvery,
        rounds,
      );

  Duration get _cycleLength {
    final every = longBreakEvery ?? 1;
    return (focus! + shortBreak!) * every +
        (longBreak == null ? Duration.zero : longBreak! - shortBreak!);
  }

  TimerPhase _phaseOf(int index) {
    if (index.isEven) return TimerPhase.focus;
    final every = longBreakEvery;
    return every != null && (index ~/ 2 + 1) % every == 0
        ? TimerPhase.longBreak
        : TimerPhase.shortBreak;
  }

  Duration _lengthOf(int index) => switch (_phaseOf(index)) {
        TimerPhase.focus => focus!,
        TimerPhase.shortBreak => shortBreak!,
        TimerPhase.longBreak => longBreak!,
      };

  void _checkIntervals() {
    if (mode != TimerMode.intervals) {
      throw StateError('Only interval plans have segments');
    }
  }

  static void _positive(Duration value, String name) {
    if (value <= Duration.zero) throw ArgumentError.value(value, name);
  }
}
