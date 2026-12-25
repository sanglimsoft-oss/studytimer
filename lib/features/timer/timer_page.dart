import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:studytimer_core/studytimer_core.dart';

import '../../core/strings.dart';
import '../../data/app_data.dart';
import '../../state/app_controller.dart';
import '../widgets.dart';
import 'session_done_view.dart';

/// The running timer, then the confirmation once it has stopped.
class TimerPage extends ConsumerStatefulWidget {
  const TimerPage({super.key});

  @override
  ConsumerState<TimerPage> createState() => _TimerPageState();
}

class _TimerPageState extends ConsumerState<TimerPage> {
  late final Timer _ticker;
  int? _segment;

  @override
  void initState() {
    super.initState();
    // Only redraws; the time itself comes from stored timestamps.
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) => _tick());
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  void _tick() {
    final controller = ref.read(appProvider.notifier);
    final timer = ref.read(appProvider).timer;
    if (timer == null || timer.state.status != TimerStatus.running) return;
    if (timer.state.plan.mode == TimerMode.intervals) {
      final index = timer.state.position(controller.now)?.index;
      if (_segment != null && index != _segment) {
        HapticFeedback.heavyImpact();
      }
      _segment = index;
    }
    controller.sync();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appProvider);
    final timer = data.timer;
    if (timer == null) return const Scaffold();
    final stopped = timer.state.status == TimerStatus.stopped;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          stopped
              ? context.t('Session complete', '세션 완료')
              : context.t('Timer', '타이머'),
        ),
      ),
      body: SafeArea(
        child: stopped
            ? const SessionDoneView()
            : _Running(data: data, timer: timer),
      ),
    );
  }
}

class _Running extends ConsumerWidget {
  const _Running({required this.data, required this.timer});

  final AppData data;
  final ActiveTimer timer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(appProvider.notifier);
    final theme = Theme.of(context);
    final state = timer.state;
    final now = controller.now;
    final subject = data.subject(timer.subjectId);
    final paused = state.status == TimerStatus.paused;
    final elapsed = state.elapsed(now);

    var label = context.t('Elapsed', '지난 시간');
    var shown = elapsed;
    double? progress;
    String? detail;
    if (state.plan.mode == TimerMode.countDown) {
      final total = state.plan.totalDuration!;
      label = context.t('Remaining', '남은 시간');
      shown = _roundUp(total - elapsed);
      progress = elapsed.inMilliseconds / total.inMilliseconds;
    } else if (state.plan.mode == TimerMode.intervals) {
      final position = state.position(now);
      if (position != null) {
        label = switch (position.phase) {
          TimerPhase.focus => context.t('Focus', '집중'),
          TimerPhase.shortBreak => context.t('Break', '휴식'),
          TimerPhase.longBreak => context.t('Long break', '긴 휴식'),
        };
        shown = _roundUp(position.end - elapsed);
        progress =
            (elapsed - position.start).inMilliseconds /
            (position.end - position.start).inMilliseconds;
        final rounds = state.plan.rounds;
        final round = rounds == null
            ? '${position.round}'
            : '${position.round}/$rounds';
        final studied = controller.focusRanges().fold(
          Duration.zero,
          (sum, range) => sum + range.duration,
        );
        detail = context.t(
          'Round $round · studied ${context.span(studied)}',
          '$round회차 · 공부 ${context.span(studied)}',
        );
      }
    }

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (subject != null) ...[
                  SubjectDot(subject.color),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      subject.name,
                      style: theme.textTheme.titleLarge,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 32),
            Text(
              paused ? '$label · ${context.t('Paused', '일시정지')}' : label,
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                clockText(shown),
                key: const ValueKey('clock'),
                style: const TextStyle(
                  fontSize: 88,
                  fontWeight: FontWeight.w300,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
            if (progress != null) ...[
              const SizedBox(height: 8),
              LinearProgressIndicator(
                minHeight: 6,
                value: progress.clamp(0, 1),
              ),
            ],
            if (detail != null) ...[
              const SizedBox(height: 12),
              Text(detail, textAlign: TextAlign.center),
            ],
            const SizedBox(height: 40),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.center,
              children: [
                FilledButton.icon(
                  icon: Icon(paused ? Icons.play_arrow : Icons.pause),
                  label: Text(
                    paused
                        ? context.t('Resume', '계속')
                        : context.t('Pause', '일시정지'),
                  ),
                  onPressed: paused
                      ? controller.resumeTimer
                      : controller.pauseTimer,
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.stop),
                  label: Text(context.t('Finish', '종료')),
                  onPressed: controller.stopTimer,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// A countdown shows 00:00 only when it is really over.
  static Duration _roundUp(Duration value) =>
      Duration(seconds: (value.inMilliseconds / 1000).ceil());
}
