import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:studytimer_core/studytimer_core.dart';

import '../../core/app_info.dart';
import '../../core/strings.dart';
import '../../state/app_controller.dart';
import '../settings/settings_page.dart';
import '../stats/stats_page.dart';
import '../subjects/subject_edit_page.dart';
import '../timer/timer_page.dart';
import '../widgets.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _resume);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final hadTimer = ref.read(appProvider).timer != null;
      _resume();
      if (hadTimer) _openTimer();
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _resume() {
    final controller = ref.read(appProvider.notifier);
    controller.sync();
    if (ref.read(appProvider).timer?.state.status == TimerStatus.running) {
      controller.refreshAlerts();
    }
    // The date may have changed while the app was away.
    setState(() {});
  }

  void _push(Widget page) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => page))
          .then((_) {
            if (mounted) setState(() {});
          });

  void _openTimer() => _push(const TimerPage());

  void _start(String subjectId) {
    ref.read(appProvider.notifier).startTimer(subjectId);
    _openTimer();
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appProvider);
    final controller = ref.read(appProvider.notifier);
    final today = const DayCalendar.local().dateOf(controller.now);
    final stats = Statistics(data.log.sessions).day(today);
    final goal = data.settings.goal;
    final active = data.timer;
    final open = [
      for (final s in data.subjects)
        if (!s.archived) s,
    ];
    final archived = [
      for (final s in data.subjects)
        if (s.archived) s,
    ];
    final theme = Theme.of(context);

    Widget row(Subject subject) => ListTile(
      key: ValueKey('subject-${subject.id}'),
      contentPadding: const EdgeInsets.only(left: 16, right: 8),
      leading: SubjectDot(subject.color),
      minLeadingWidth: 16,
      title: Text(subject.name, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        context.span(stats.bySubject[subject.id] ?? Duration.zero),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: context.t('Edit subject', '과목 편집'),
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _push(SubjectEditPage(subject: subject)),
          ),
          if (!subject.archived)
            IconButton.filled(
              tooltip: context.t('Start', '시작'),
              icon: const Icon(Icons.play_arrow),
              onPressed: active == null ? () => _start(subject.id) : null,
            ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(context.korean ? AppInfo.nameKo : AppInfo.nameEn),
        actions: [
          IconButton(
            tooltip: context.t('Statistics', '통계'),
            icon: const Icon(Icons.bar_chart),
            onPressed: () => _push(const StatsPage()),
          ),
          IconButton(
            tooltip: context.t('Settings', '설정'),
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => _push(const SettingsPage()),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.t('Today', '오늘'),
                    style: theme.textTheme.labelLarge,
                  ),
                  Text(
                    context.span(stats.total),
                    key: const ValueKey('today-total'),
                    style: theme.textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (goal != null) ...[
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      minHeight: 6,
                      value: (stats.total.inSeconds / goal.inSeconds).clamp(
                        0,
                        1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      stats.total >= goal
                          ? context.t(
                              'Daily goal of ${context.span(goal)} reached',
                              '일일 목표 ${context.span(goal)} 달성',
                            )
                          : context.t(
                              'Daily goal ${context.span(goal)}',
                              '일일 목표 ${context.span(goal)}',
                            ),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
            if (active != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Card(
                  color: theme.colorScheme.secondaryContainer,
                  child: ListTile(
                    leading: const Icon(Icons.timer_outlined),
                    title: Text(switch (active.state.status) {
                      TimerStatus.stopped => context.t(
                        'Session not saved yet',
                        '저장하지 않은 세션',
                      ),
                      TimerStatus.paused => context.t(
                        'Timer paused',
                        '타이머 일시정지',
                      ),
                      _ => context.t('Timer running', '타이머 실행 중'),
                    }),
                    subtitle: Text(
                      data.subject(active.subjectId)?.name ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _openTimer,
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SegmentedButton<TimerMode>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: TimerMode.countUp,
                    label: Text(context.t('Count up', '올림')),
                  ),
                  ButtonSegment(
                    value: TimerMode.countDown,
                    label: Text(context.t('Countdown', '내림')),
                  ),
                  ButtonSegment(
                    value: TimerMode.intervals,
                    label: Text(context.t('Intervals', '간격')),
                  ),
                ],
                selected: {data.settings.mode},
                onSelectionChanged: (value) => controller.updateSettings(
                  data.settings.copyWith(mode: value.first),
                ),
              ),
            ),
            ListTile(
              dense: true,
              title: Text(switch (data.settings.mode) {
                TimerMode.countUp => context.t(
                  'Counts until you stop',
                  '끝낼 때까지 시간을 잽니다',
                ),
                TimerMode.countDown => context.t(
                  'Counts down ${context.minutes(data.settings.countdownMinutes)}',
                  '${context.minutes(data.settings.countdownMinutes)}부터 줄어듭니다',
                ),
                TimerMode.intervals => context.t(
                  'Focus ${context.minutes(data.settings.focusMinutes)} · '
                      'break ${context.minutes(data.settings.shortBreakMinutes)}',
                  '집중 ${context.minutes(data.settings.focusMinutes)} · '
                      '휴식 ${context.minutes(data.settings.shortBreakMinutes)}',
                ),
              }),
              trailing: const Icon(Icons.tune),
              onTap: () => _push(const SettingsPage()),
            ),
            const Divider(),
            for (final subject in open) row(subject),
            if (open.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  context.t(
                    'Add a subject to start timing.',
                    '과목을 추가하면 시간을 잴 수 있습니다.',
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: OutlinedButton.icon(
                icon: const Icon(Icons.add),
                label: Text(context.t('Add subject', '과목 추가')),
                onPressed: () => _push(const SubjectEditPage()),
              ),
            ),
            if (archived.isNotEmpty)
              ExpansionTile(
                title: Text(context.t('Archived', '보관한 과목')),
                children: [for (final subject in archived) row(subject)],
              ),
          ],
        ),
      ),
    );
  }
}
