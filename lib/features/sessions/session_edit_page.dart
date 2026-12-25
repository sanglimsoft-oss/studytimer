import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:studytimer_core/studytimer_core.dart';

import '../../core/strings.dart';
import '../../state/app_controller.dart';
import '../widgets.dart';
import 'subject_field.dart';

class SessionEditPage extends ConsumerStatefulWidget {
  const SessionEditPage({super.key, this.session});

  /// Null when adding a record by hand.
  final Session? session;

  @override
  ConsumerState<SessionEditPage> createState() => _SessionEditPageState();
}

class _SessionEditPageState extends ConsumerState<SessionEditPage> {
  late final _memo = TextEditingController(text: widget.session?.memo ?? '');
  late String _subjectId =
      widget.session?.subjectId ??
      ref.read(appProvider).subjects.firstWhere((s) => !s.archived).id;
  late DateTime _end = widget.session?.end.toLocal() ?? _thisMinute();
  late DateTime _start =
      widget.session?.start.toLocal() ??
      _end.subtract(const Duration(hours: 1));

  DateTime _thisMinute() {
    final now = ref.read(appProvider.notifier).now.toLocal();
    return DateTime(now.year, now.month, now.day, now.hour, now.minute);
  }

  @override
  void dispose() {
    _memo.dispose();
    super.dispose();
  }

  String? _problem(BuildContext context) {
    if (!_end.isAfter(_start)) {
      return context.t(
        'The end must be after the start.',
        '종료 시각은 시작 시각보다 뒤여야 합니다.',
      );
    }
    if (_end.difference(_start) > const Duration(hours: 24)) {
      return context.t(
        'A session can be at most 24 hours.',
        '세션은 24시간까지 기록할 수 있습니다.',
      );
    }
    if (_end.isAfter(ref.read(appProvider.notifier).now)) {
      return context.t(
        'The end cannot be in the future.',
        '종료 시각은 지금보다 뒤일 수 없습니다.',
      );
    }
    return null;
  }

  Future<DateTime?> _pickDate(DateTime from) async {
    final date = await showDatePicker(
      context: context,
      initialDate: from,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null) return null;
    return DateTime(
      date.year,
      date.month,
      date.day,
      from.hour,
      from.minute,
      from.second,
    );
  }

  Future<DateTime?> _pickTime(DateTime from) async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(from),
    );
    if (time == null) return null;
    return DateTime(
      from.year,
      from.month,
      from.day,
      time.hour,
      time.minute,
      from.second,
    );
  }

  Widget _moment(
    String label,
    DateTime value,
    ValueChanged<DateTime> onChanged,
  ) {
    Future<void> change(Future<DateTime?> Function(DateTime) pick) async {
      final picked = await pick(value);
      if (picked != null && mounted) setState(() => onChanged(picked));
    }

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: () => change(_pickDate),
                child: Text(
                  MaterialLocalizations.of(context).formatMediumDate(value),
                ),
              ),
              OutlinedButton(
                onPressed: () => change(_pickTime),
                child: Text(context.time(value)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final controller = ref.read(appProvider.notifier);
    final old = widget.session;
    final next = Session(
      id: old?.id ?? controller.newId(),
      subjectId: _subjectId,
      start: _start,
      end: _end,
      memo: _memo.text.trim(),
    );
    if (ref.read(appProvider).log.overlapping(next).isNotEmpty) {
      final ok = await confirm(
        context,
        title: context.t('Overlapping time', '시간이 겹칩니다'),
        message: context.t(
          'This overlaps another record. Both will be counted.',
          '다른 기록과 시간이 겹칩니다. 두 기록이 모두 합산됩니다.',
        ),
        action: context.t('Save anyway', '그래도 저장'),
      );
      if (!ok || !mounted) return;
    }
    old == null ? controller.addSession(next) : controller.updateSession(next);
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    final ok = await confirm(
      context,
      title: context.t('Delete this record?', '이 기록을 삭제할까요?'),
      action: context.t('Delete', '삭제'),
    );
    if (!ok || !mounted) return;
    ref.read(appProvider.notifier).deleteSession(widget.session!.id);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final problem = _problem(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.session == null
              ? context.t('Add record', '기록 추가')
              : context.t('Edit record', '기록 수정'),
        ),
        actions: [
          if (widget.session != null)
            IconButton(
              tooltip: context.t('Delete', '삭제'),
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SubjectField(
              value: _subjectId,
              onChanged: (id) => setState(() => _subjectId = id),
            ),
            _moment(context.t('Start', '시작'), _start, (v) => _start = v),
            _moment(context.t('End', '종료'), _end, (v) => _end = v),
            const SizedBox(height: 16),
            Text(
              problem ?? context.span(_end.difference(_start)),
              style: problem == null
                  ? Theme.of(context).textTheme.titleLarge
                  : TextStyle(color: Theme.of(context).colorScheme.error),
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
              onPressed: problem == null ? _save : null,
              child: Text(context.t('Save', '저장')),
            ),
          ],
        ),
      ),
    );
  }
}
