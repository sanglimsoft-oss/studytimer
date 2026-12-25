import 'package:flutter/material.dart';

import '../core/strings.dart';

/// The color mark of a subject.
class SubjectDot extends StatelessWidget {
  const SubjectDot(this.color, {super.key, this.size = 14});

  /// Null when the subject is gone.
  final int? color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color == null
          ? Theme.of(context).colorScheme.outline
          : Color(color!),
      shape: BoxShape.circle,
    ),
  );
}

/// Asks before something is thrown away.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String action,
  String? message,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: message == null ? null : Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(context.t('Cancel', '취소')),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return result ?? false;
}
