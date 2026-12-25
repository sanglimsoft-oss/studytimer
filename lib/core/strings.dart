import 'package:flutter/material.dart';

/// English and Korean text side by side, plus duration formats.
extension Strings on BuildContext {
  bool get korean => Localizations.localeOf(this).languageCode == 'ko';

  String t(String en, String ko) => korean ? ko : en;

  /// `1h 25m` / `1시간 25분`; below a minute `30s` / `30초`.
  String span(Duration value) {
    if (value > Duration.zero && value.inMinutes == 0) {
      return t('${value.inSeconds}s', '${value.inSeconds}초');
    }
    return minutes(value.inMinutes);
  }

  String minutes(int total) {
    final h = total ~/ 60;
    final m = total % 60;
    if (h == 0) return t('${m}m', '$m분');
    if (m == 0) return t('${h}h', '$h시간');
    return t('${h}h ${m}m', '$h시간 $m분');
  }

  String time(DateTime instant) =>
      MaterialLocalizations.of(this).formatTimeOfDay(
        TimeOfDay.fromDateTime(instant.toLocal()),
        alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(this),
      );
}

/// `mm:ss`, or `h:mm:ss` from an hour on.
String clockText(Duration value) {
  String two(int n) => n.toString().padLeft(2, '0');
  final s = value.inSeconds;
  final tail = '${two(s ~/ 60 % 60)}:${two(s % 60)}';
  return s >= 3600 ? '${s ~/ 3600}:$tail' : tail;
}
