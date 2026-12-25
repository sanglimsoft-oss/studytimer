import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sanglimsoft_design/sanglimsoft_design.dart';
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

  /// The subject the round button starts; the first one until one is picked.
  String? _picked;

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
    final selected =
        open.where((s) => s.id == _picked).firstOrNull ?? open.firstOrNull;
    final addLabel = context.t('Add subject', '과목 추가');
    void add() => _push(const SubjectEditPage());
    String spent(Subject subject) =>
        context.span(stats.bySubject[subject.id] ?? Duration.zero);
    Widget editButton(Subject subject) => IconButton(
      tooltip: context.t('Edit subject', '과목 편집'),
      icon: const Icon(Icons.edit_outlined),
      onPressed: () => _push(SubjectEditPage(subject: subject)),
    );

    Widget tile(Subject subject) => Stack(
      key: ValueKey('subject-${subject.id}'),
      fit: StackFit.expand,
      children: [
        SlTile(
          label: subject.name,
          value: spent(subject),
          selected: subject.id == selected?.id,
          onTap: () => setState(() => _picked = subject.id),
        ),
        Positioned(
          top: SlGap.m,
          right: SlGap.m,
          child: IgnorePointer(child: SubjectDot(subject.color)),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(context.korean ? AppInfo.nameKo : AppInfo.nameEn),
        actions: [
          if (selected != null) editButton(selected),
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
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.all(SlGap.m),
          children: [
            Center(
              child: RingGauge(
                progress: goal == null
                    ? 0
                    : stats.total.inSeconds / goal.inSeconds,
                size: 240,
                child: HeroNumber(
                  context.span(stats.total),
                  key: const ValueKey('today-total'),
                  caption: context.t('Today', '오늘'),
                ),
              ),
            ),
            if (goal != null)
              Padding(
                padding: const EdgeInsets.only(top: SlGap.s),
                child: Text(
                  stats.total >= goal
                      ? context.t(
                          'Daily goal of ${context.span(goal)} reached',
                          '일일 목표 ${context.span(goal)} 달성',
                        )
                      : context.t(
                          'Daily goal ${context.span(goal)}',
                          '일일 목표 ${context.span(goal)}',
                        ),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
              ),
            const SizedBox(height: SlGap.m),
            if (active != null)
              Padding(
                padding: const EdgeInsets.only(bottom: SlGap.m),
                child: Card(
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
            if (open.isEmpty)
              Padding(
                padding: const EdgeInsets.all(SlGap.l),
                child: Text(
                  context.t(
                    'Add a subject to start timing.',
                    '과목을 추가하면 시간을 잴 수 있습니다.',
                  ),
                  textAlign: TextAlign.center,
                ),
              )
            else
              GridView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: tileGrid(context),
                children: [
                  for (final subject in open) tile(subject),
                  SlTile(label: addLabel, icon: Icons.add, onTap: add),
                ],
              ),
            const SizedBox(height: SlGap.m),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: SlGap.s,
              runSpacing: SlGap.s,
              children: [
                for (final (mode, label) in [
                  (TimerMode.countUp, context.t('Count up', '올림')),
                  (TimerMode.countDown, context.t('Countdown', '내림')),
                  (TimerMode.intervals, context.t('Intervals', '간격')),
                ])
                  ChoiceChip(
                    label: Text(label),
                    selected: data.settings.mode == mode,
                    onSelected: (_) => controller.updateSettings(
                      data.settings.copyWith(mode: mode),
                    ),
                  ),
              ],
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
            if (archived.isNotEmpty)
              ExpansionTile(
                title: Text(context.t('Archived', '보관한 과목')),
                children: [
                  for (final subject in archived)
                    ListTile(
                      key: ValueKey('subject-${subject.id}'),
                      leading: SubjectDot(subject.color),
                      minLeadingWidth: SlGap.m,
                      title: Text(
                        subject.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(spent(subject)),
                      trailing: editButton(subject),
                    ),
                ],
              ),
          ],
        ),
      ),
      bottomNavigationBar: open.isEmpty
          ? ActionDock(
              action: ActionDot(
                icon: Icons.add,
                tooltip: addLabel,
                onPressed: add,
              ),
              title: addLabel,
              onTap: add,
            )
          : SafeArea(
              top: false,
              minimum: const EdgeInsets.all(SlGap.m),
              child: Center(
                heightFactor: 1,
                child: ActionDot(
                  size: 64,
                  icon: Icons.play_arrow,
                  tooltip: context.t('Start', '시작'),
                  onPressed: active == null ? () => _start(selected!.id) : null,
                ),
              ),
            ),
    );
  }
}
