import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../state/app_controller.dart';
import '../sessions/subject_field.dart';
import '../widgets.dart';

/// Confirms subject and time of a stopped timer and takes a memo.
class SessionDoneView extends ConsumerStatefulWidget {
  const SessionDoneView({super.key});

  @override
  ConsumerState<SessionDoneView> createState() => _SessionDoneViewState();
}

class _SessionDoneViewState extends ConsumerState<SessionDoneView> {
  final _memo = TextEditingController();
  late String _subjectId = ref.read(appProvider).timer!.subjectId;

  @override
  void dispose() {
    _memo.dispose();
    super.dispose();
  }

  void _save() {
    final messenger = ScaffoldMessenger.of(context);
    final message = context.t('Daily goal reached', '오늘 목표를 달성했습니다');
    final navigator = Navigator.of(context);
    final reached = ref
        .read(appProvider.notifier)
        .saveTimer(subjectId: _subjectId, memo: _memo.text);
    navigator.pop();
    if (reached) messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _discard() async {
    final ok = await confirm(
      context,
      title: context.t('Discard this session?', '이 세션을 버릴까요?'),
      action: context.t('Discard', '버리기'),
    );
    if (!ok || !mounted) return;
    final navigator = Navigator.of(context);
    ref.read(appProvider.notifier).discardTimer();
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ranges = ref.read(appProvider.notifier).focusRanges();
    final total = ranges.fold(
      Duration.zero,
      (sum, range) => sum + range.duration,
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(context.t('Study time', '공부 시간')),
        Text(
          context.span(total),
          key: const ValueKey('done-total'),
          style: theme.textTheme.displaySmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        if (ranges.isNotEmpty)
          Text(
            '${context.time(ranges.first.start)} – '
            '${context.time(ranges.last.end)}',
          )
        else
          Text(context.t('There is nothing to save.', '저장할 시간이 없습니다.')),
        const SizedBox(height: 24),
        SubjectField(
          value: _subjectId,
          onChanged: (id) => setState(() => _subjectId = id),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _memo,
          maxLength: 200,
          minLines: 2,
          maxLines: 4,
          decoration: InputDecoration(
            labelText: context.t('Memo', '메모'),
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: ranges.isEmpty ? null : _save,
          child: Text(context.t('Save', '저장')),
        ),
        TextButton(
          onPressed: _discard,
          child: Text(context.t('Discard', '버리기')),
        ),
      ],
    );
  }
}
