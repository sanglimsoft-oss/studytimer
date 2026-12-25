import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/strings.dart';
import '../../state/app_controller.dart';
import '../widgets.dart';

/// Picks a subject; archived ones show only when already chosen.
class SubjectField extends ConsumerWidget {
  const SubjectField({super.key, required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subjects = ref.watch(appProvider).subjects;
    return DropdownButtonFormField<String>(
      initialValue: subjects.any((s) => s.id == value) ? value : null,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: context.t('Subject', '과목'),
        border: const OutlineInputBorder(),
      ),
      items: [
        for (final subject in subjects)
          if (!subject.archived || subject.id == value)
            DropdownMenuItem(
              value: subject.id,
              child: Row(
                children: [
                  SubjectDot(subject.color),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(subject.name, overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
            ),
      ],
      onChanged: (id) {
        if (id != null) onChanged(id);
      },
    );
  }
}
