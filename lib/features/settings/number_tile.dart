import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/strings.dart';

/// A number with step buttons; tapping the row types it in.
class NumberTile extends StatelessWidget {
  const NumberTile({
    super.key,
    required this.title,
    required this.value,
    required this.max,
    required this.label,
    required this.onChanged,
    this.min = 0,
    this.step = 1,
  });

  final String title;
  final int value;
  final int min;
  final int max;
  final int step;
  final String Function(int) label;
  final ValueChanged<int> onChanged;

  Future<void> _type(BuildContext context) async {
    var text = '$value';
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextFormField(
          initialValue: text,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(4),
          ],
          decoration: InputDecoration(helperText: '$min – $max'),
          onChanged: (v) => text = v,
          onFieldSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.t('Cancel', '취소')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, text),
            child: Text(context.t('OK', '확인')),
          ),
        ],
      ),
    );
    final number = int.tryParse(result ?? '');
    if (number != null) onChanged(number.clamp(min, max));
  }

  @override
  Widget build(BuildContext context) => ListTile(
    title: Text(title),
    subtitle: Text(label(value)),
    onTap: () => _type(context),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: context.t('Decrease', '줄이기'),
          icon: const Icon(Icons.remove),
          onPressed: value > min
              ? () => onChanged((value - step).clamp(min, max))
              : null,
        ),
        IconButton(
          tooltip: context.t('Increase', '늘리기'),
          icon: const Icon(Icons.add),
          onPressed: value < max
              ? () => onChanged((value + step).clamp(min, max))
              : null,
        ),
      ],
    ),
  );
}
