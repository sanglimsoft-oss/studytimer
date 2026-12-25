import 'package:studytimer_core/studytimer_core.dart';

/// Timer lengths, goal and notification choices.
final class Settings {
  const Settings({
    this.goalMinutes = 120,
    this.mode = TimerMode.countUp,
    this.countdownMinutes = 50,
    this.focusMinutes = 25,
    this.shortBreakMinutes = 5,
    this.longBreakMinutes = 15,
    this.longBreakEvery = 4,
    this.rounds = 0,
    this.alerts = true,
    this.askedPermission = false,
  });

  factory Settings.fromJson(Object? json) {
    final map = json is Map<String, Object?> ? json : const <String, Object?>{};
    const d = Settings();
    int number(String key, int fallback, int min, int max) {
      final value = map[key];
      return value is int ? value.clamp(min, max) : fallback;
    }

    return Settings(
      goalMinutes: number('goalMinutes', d.goalMinutes, 0, 1440),
      mode: TimerMode.values.asNameMap()[map['mode']] ?? d.mode,
      countdownMinutes: number('countdownMinutes', d.countdownMinutes, 1, 720),
      focusMinutes: number('focusMinutes', d.focusMinutes, 1, 240),
      shortBreakMinutes: number(
        'shortBreakMinutes',
        d.shortBreakMinutes,
        1,
        120,
      ),
      longBreakMinutes: number('longBreakMinutes', d.longBreakMinutes, 1, 120),
      longBreakEvery: number('longBreakEvery', d.longBreakEvery, 0, 12),
      rounds: number('rounds', d.rounds, 0, 24),
      alerts: map['alerts'] != false,
      askedPermission: map['askedPermission'] == true,
    );
  }

  /// Daily goal; 0 turns it off.
  final int goalMinutes;

  /// The timer kind picked last.
  final TimerMode mode;
  final int countdownMinutes;
  final int focusMinutes;
  final int shortBreakMinutes;
  final int longBreakMinutes;

  /// Long break after this many rounds; 0 turns it off.
  final int longBreakEvery;

  /// Focus rounds; 0 repeats until stopped.
  final int rounds;
  final bool alerts;
  final bool askedPermission;

  Duration? get goal =>
      goalMinutes == 0 ? null : Duration(minutes: goalMinutes);

  TimerPlan get plan => switch (mode) {
    TimerMode.countUp => const TimerPlan.countUp(),
    TimerMode.countDown => TimerPlan.countDown(
      Duration(minutes: countdownMinutes),
    ),
    TimerMode.intervals => TimerPlan.intervals(
      focus: Duration(minutes: focusMinutes),
      shortBreak: Duration(minutes: shortBreakMinutes),
      longBreak: longBreakEvery == 0
          ? null
          : Duration(minutes: longBreakMinutes),
      longBreakEvery: longBreakEvery == 0 ? null : longBreakEvery,
      rounds: rounds == 0 ? null : rounds,
    ),
  };

  Settings copyWith({
    int? goalMinutes,
    TimerMode? mode,
    int? countdownMinutes,
    int? focusMinutes,
    int? shortBreakMinutes,
    int? longBreakMinutes,
    int? longBreakEvery,
    int? rounds,
    bool? alerts,
    bool? askedPermission,
  }) => Settings(
    goalMinutes: goalMinutes ?? this.goalMinutes,
    mode: mode ?? this.mode,
    countdownMinutes: countdownMinutes ?? this.countdownMinutes,
    focusMinutes: focusMinutes ?? this.focusMinutes,
    shortBreakMinutes: shortBreakMinutes ?? this.shortBreakMinutes,
    longBreakMinutes: longBreakMinutes ?? this.longBreakMinutes,
    longBreakEvery: longBreakEvery ?? this.longBreakEvery,
    rounds: rounds ?? this.rounds,
    alerts: alerts ?? this.alerts,
    askedPermission: askedPermission ?? this.askedPermission,
  );

  Map<String, Object?> toJson() => {
    'goalMinutes': goalMinutes,
    'mode': mode.name,
    'countdownMinutes': countdownMinutes,
    'focusMinutes': focusMinutes,
    'shortBreakMinutes': shortBreakMinutes,
    'longBreakMinutes': longBreakMinutes,
    'longBreakEvery': longBreakEvery,
    'rounds': rounds,
    'alerts': alerts,
    'askedPermission': askedPermission,
  };
}

/// The timer on screen: running, paused, or stopped and not yet saved.
final class ActiveTimer {
  const ActiveTimer(this.subjectId, this.state);

  factory ActiveTimer.fromJson(Map<String, Object?> json) => ActiveTimer(
    json['subjectId']! as String,
    TimerState.fromJson(json['state']),
  );

  final String subjectId;
  final TimerState state;

  Map<String, Object?> toJson() => {
    'subjectId': subjectId,
    'state': state.toJson(),
  };
}

/// Everything the app stores, as one value.
final class AppData {
  AppData({
    this.subjects = const [],
    SessionLog? log,
    this.settings = const Settings(),
    this.timer,
  }) : log = log ?? SessionLog();

  factory AppData.fromJson(Object? json) {
    final map = json! as Map<String, Object?>;
    final timer = map['timer'];
    return AppData(
      subjects: [
        for (final item in map['subjects']! as List<Object?>)
          Subject.fromJson(item),
      ],
      log: SessionLog.fromJson(map['log']),
      settings: Settings.fromJson(map['settings']),
      timer: timer == null
          ? null
          : ActiveTimer.fromJson(timer as Map<String, Object?>),
    );
  }

  final List<Subject> subjects;
  final SessionLog log;
  final Settings settings;
  final ActiveTimer? timer;

  Subject? subject(String id) {
    for (final subject in subjects) {
      if (subject.id == id) return subject;
    }
    return null;
  }

  AppData copyWith({
    List<Subject>? subjects,
    SessionLog? log,
    Settings? settings,
    ActiveTimer? Function()? timer,
  }) => AppData(
    subjects: subjects ?? this.subjects,
    log: log ?? this.log,
    settings: settings ?? this.settings,
    timer: timer == null ? this.timer : timer(),
  );

  Map<String, Object?> toJson() => {
    'subjects': [for (final subject in subjects) subject.toJson()],
    'log': log.toJson(),
    'settings': settings.toJson(),
    'timer': timer?.toJson(),
  };
}
