import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:studytimer_core/studytimer_core.dart';

import '../../core/strings.dart';
import '../../state/app_controller.dart';
import '../sessions/session_edit_page.dart';
import '../widgets.dart';

enum Period { day, week, month }

class StatsPage extends ConsumerStatefulWidget {
  const StatsPage({super.key});

  @override
  ConsumerState<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends ConsumerState<StatsPage> {
  Period _period = Period.week;
  late CalendarDate _date = _today;

  CalendarDate get _today =>
      const DayCalendar.local().dateOf(ref.read(appProvider.notifier).now);

  void _move(int step) => setState(() {
    _date = switch (_period) {
      Period.day => _date.addDays(step),
      Period.week => _date.addDays(7 * step),
      Period.month => CalendarDate(_date.year, _date.month + step, 1),
    };
  });

  static DateTime _asDate(CalendarDate d) => DateTime(d.year, d.month, d.day);

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appProvider);
    final theme = Theme.of(context);
    final words = MaterialLocalizations.of(context);
    final statistics = Statistics(data.log.sessions);
    // The localizations count Sunday as 0, the calendar as 7.
    final first = words.firstDayOfWeekIndex;
    final stats = switch (_period) {
      Period.day => statistics.day(_date),
      Period.week => statistics.week(_date, weekStart: first == 0 ? 7 : first),
      Period.month => statistics.month(_date.year, _date.month),
    };
    final title = switch (_period) {
      Period.day => words.formatMediumDate(_asDate(stats.from)),
      Period.week =>
        '${words.formatShortMonthDay(_asDate(stats.from))} – '
            '${words.formatShortMonthDay(_asDate(stats.to))}',
      Period.month => words.formatMonthYear(_asDate(stats.from)),
    };
    final goal = data.settings.goal;
    final current = goal == null ? 0 : statistics.currentStreak(_today, goal);
    final best = goal == null ? 0 : statistics.longestStreak(goal);
    final subjects = stats.bySubject.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    const calendar = DayCalendar.local();
    final from = calendar.startOfDay(stats.from);
    final to = calendar.startOfDay(stats.to.addDays(1));
    final sessions = [
      for (final s in data.log.sessions.reversed)
        if (s.start.isBefore(to) && s.end.isAfter(from)) s,
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(context.t('Statistics', '통계')),
        actions: [
          IconButton(
            tooltip: context.t('Add record', '기록 추가'),
            icon: const Icon(Icons.add),
            onPressed: data.subjects.any((s) => !s.archived)
                ? () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SessionEditPage(),
                    ),
                  )
                : null,
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SegmentedButton<Period>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: Period.day,
                  label: Text(context.t('Day', '일')),
                ),
                ButtonSegment(
                  value: Period.week,
                  label: Text(context.t('Week', '주')),
                ),
                ButtonSegment(
                  value: Period.month,
                  label: Text(context.t('Month', '월')),
                ),
              ],
              selected: {_period},
              onSelectionChanged: (v) => setState(() => _period = v.first),
            ),
            Row(
              children: [
                IconButton(
                  tooltip: context.t('Previous', '이전'),
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => _move(-1),
                ),
                Expanded(child: Text(title, textAlign: TextAlign.center)),
                IconButton(
                  tooltip: context.t('Next', '다음'),
                  icon: const Icon(Icons.chevron_right),
                  onPressed: stats.to.compareTo(_today) < 0
                      ? () => _move(1)
                      : null,
                ),
              ],
            ),
            Text(
              context.span(stats.total),
              key: const ValueKey('period-total'),
              textAlign: TextAlign.center,
              style: theme.textTheme.displayMedium?.copyWith(
                fontWeight: FontWeight.w200,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            if (goal != null)
              Text(
                context.t(
                  'Goal streak: $current d (best $best d)',
                  '목표 연속 달성 $current일 (최고 $best일)',
                ),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            if (_period != Period.day) ...[
              const SizedBox(height: 16),
              DayBars(stats: stats, goal: goal),
            ],
            if (subjects.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text(
                context.t('By subject', '과목별'),
                style: theme.textTheme.titleMedium,
              ),
              for (final entry in subjects)
                _SubjectBar(
                  name: data.subject(entry.key)?.name ?? '',
                  color: data.subject(entry.key)?.color,
                  time: entry.value,
                  share:
                      entry.value.inMicroseconds /
                      subjects.first.value.inMicroseconds,
                ),
            ],
            const SizedBox(height: 24),
            Text(
              context.t('Records', '기록'),
              style: theme.textTheme.titleMedium,
            ),
            if (sessions.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  context.t('No study in this period.', '이 기간에 기록이 없습니다.'),
                  textAlign: TextAlign.center,
                ),
              ),
            for (final session in sessions)
              ListTile(
                key: ValueKey('session-${session.id}'),
                contentPadding: EdgeInsets.zero,
                leading: SubjectDot(data.subject(session.subjectId)?.color),
                minLeadingWidth: 16,
                title: Text(
                  '${data.subject(session.subjectId)?.name ?? ''} · '
                  '${context.span(session.duration)}',
                ),
                subtitle: Text(
                  [
                    '${words.formatShortMonthDay(session.start.toLocal())} '
                        '${context.time(session.start)} – '
                        '${context.time(session.end)}',
                    if (session.memo.isNotEmpty) session.memo,
                  ].join('\n'),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => SessionEditPage(session: session),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// One bar per date of the period.
class DayBars extends StatelessWidget {
  const DayBars({super.key, required this.stats, this.goal});

  final StudyStats stats;
  final Duration? goal;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final words = MaterialLocalizations.of(context);
    final dates = <CalendarDate>[
      for (var d = stats.from; d.compareTo(stats.to) <= 0; d = d.addDays(1)) d,
    ];
    var top = goal ?? Duration.zero;
    for (final value in stats.byDate.values) {
      if (value > top) top = value;
    }
    final week = dates.length <= 7;
    return SizedBox(
      height: 160,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final date in dates)
            Expanded(
              child: Semantics(
                label:
                    '${words.formatShortMonthDay(DateTime(date.year, date.month, date.day))} '
                    '${context.span(stats.byDate[date] ?? Duration.zero)}',
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: week ? 4 : 1),
                  child: Column(
                    // A bar has no width of its own.
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: FractionallySizedBox(
                          alignment: Alignment.bottomCenter,
                          heightFactor: top == Duration.zero
                              ? 0
                              : (stats.byDate[date]?.inSeconds ?? 0) /
                                    top.inSeconds,
                          child: ColoredBox(
                            key: ValueKey('bar-$date'),
                            color:
                                goal != null &&
                                    (stats.byDate[date] ?? Duration.zero) >=
                                        goal!
                                ? scheme.primary
                                : scheme.outline,
                          ),
                        ),
                      ),
                      Divider(height: 1, color: scheme.outlineVariant),
                      SizedBox(
                        height: 20,
                        // Narrow month columns label every seventh day.
                        child: week || date.day % 7 == 1
                            ? OverflowBox(
                                minWidth: 0,
                                maxWidth: 40,
                                child: Text(
                                  week
                                      ? words.narrowWeekdays[date.weekday % 7]
                                      : '${date.day}',
                                  textScaler: TextScaler.noScaling,
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              )
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SubjectBar extends StatelessWidget {
  const _SubjectBar({
    required this.name,
    required this.color,
    required this.time,
    required this.share,
  });

  final String name;
  final int? color;
  final Duration time;
  final double share;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(name, overflow: TextOverflow.ellipsis)),
            const SizedBox(width: 8),
            Text(context.span(time)),
          ],
        ),
        const SizedBox(height: 4),
        LinearProgressIndicator(
          minHeight: 8,
          value: share,
          color: color == null ? null : Color(color!),
        ),
      ],
    ),
  );
}
