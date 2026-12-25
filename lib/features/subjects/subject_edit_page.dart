import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:studytimer_core/studytimer_core.dart';

import '../../core/strings.dart';
import '../../state/app_controller.dart';
import '../widgets.dart';

/// Muted colors that read on light and dark surfaces.
const subjectColors = [
  0xFF3D7A68,
  0xFF4A6FA5,
  0xFF7A68A6,
  0xFFA5607E,
  0xFFB05A52,
  0xFFB7793E,
  0xFF9A8A3C,
  0xFF628A4B,
  0xFF3F8591,
  0xFF8A6D5A,
  0xFF6D7785,
  0xFF5E5E9E,
];

class SubjectEditPage extends ConsumerStatefulWidget {
  const SubjectEditPage({super.key, this.subject});

  /// The subject to change, or `null` for a new one.
  final Subject? subject;

  @override
  ConsumerState<SubjectEditPage> createState() => _SubjectEditPageState();
}

class _SubjectEditPageState extends ConsumerState<SubjectEditPage> {
  late final _name = TextEditingController(text: widget.subject?.name);
  late int _color =
      widget.subject?.color ??
      subjectColors[ref.read(appProvider).subjects.length %
          subjectColors.length];

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save({bool? archived}) {
    final old = widget.subject;
    var name = _name.text.trim();
    // Archiving still works with the name field cleared.
    if (name.isEmpty && archived != null) name = old?.name ?? '';
    if (name.isEmpty) return;
    final controller = ref.read(appProvider.notifier);
    controller.putSubject(
      Subject(
        id: old?.id ?? controller.newId(),
        name: name,
        color: _color,
        archived: archived ?? old?.archived ?? false,
      ),
    );
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    final ok = await confirm(
      context,
      title: context.t('Delete this subject?', '이 과목을 삭제할까요?'),
      action: context.t('Delete', '삭제'),
    );
    if (!ok || !mounted) return;
    ref.read(appProvider.notifier).deleteSubject(widget.subject!.id);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final subject = widget.subject;
    final deletable =
        subject != null &&
        ref.read(appProvider.notifier).canDeleteSubject(subject.id);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          subject == null
              ? context.t('New subject', '새 과목')
              : context.t('Edit subject', '과목 편집'),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _name,
              autofocus: subject == null,
              maxLength: 40,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: context.t('Name', '이름'),
                border: const OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 8),
            Text(context.t('Color', '색')),
            const SizedBox(height: 8),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                for (final (index, color) in subjectColors.indexed)
                  IconButton(
                    tooltip: context.t('Color ${index + 1}', '색 ${index + 1}'),
                    isSelected: color == _color,
                    onPressed: () => setState(() => _color = color),
                    icon: CircleAvatar(
                      radius: 16,
                      backgroundColor: Color(color),
                      child: color == _color
                          ? const Icon(Icons.check, color: Colors.white)
                          : null,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _name.text.trim().isEmpty ? null : _save,
              child: Text(context.t('Save', '저장')),
            ),
            if (subject != null) ...[
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => _save(archived: !subject.archived),
                child: Text(
                  subject.archived
                      ? context.t('Restore', '다시 사용')
                      : context.t('Archive', '보관'),
                ),
              ),
              const SizedBox(height: 8),
              if (deletable)
                TextButton(
                  onPressed: _delete,
                  child: Text(context.t('Delete subject', '과목 삭제')),
                )
              else
                Text(
                  context.t(
                    'A subject with records cannot be deleted. '
                        'Archive it to hide it.',
                    '기록이 있는 과목은 삭제할 수 없습니다. 보관하면 목록에서 숨겨집니다.',
                  ),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          ],
        ),
      ),
    );
  }
}
