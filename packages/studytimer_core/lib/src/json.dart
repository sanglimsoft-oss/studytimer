final _utcTime = RegExp(
  r'^(\d{4})-(\d\d)-(\d\d)T(\d\d):(\d\d):(\d\d)(\.\d{1,6})?Z$',
);

/// Returns [json] as an object with `version: 1`, or throws.
Map<String, Object?> readObject(Object? json) {
  if (json is! Map<String, Object?>) {
    throw const FormatException('Expected a JSON object');
  }
  if (json['version'] != 1) {
    throw FormatException('Unsupported version: ${json['version']}');
  }
  return json;
}

T read<T>(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! T) throw FormatException('Missing or invalid "$key"');
  return value;
}

/// Parses a UTC timestamp as written by `DateTime.toIso8601String`.
DateTime readTime(Object? value) {
  final match = value is String ? _utcTime.firstMatch(value) : null;
  if (match == null) throw FormatException('Invalid UTC timestamp: $value');
  final time = DateTime.parse(value as String);
  // DateTime.parse rolls 02-30 over into March; reject that instead.
  final fields = [
    time.year,
    time.month,
    time.day,
    time.hour,
    time.minute,
    time.second,
  ];
  for (var i = 0; i < fields.length; i++) {
    if (fields[i] != int.parse(match[i + 1]!)) {
      throw FormatException('Invalid UTC timestamp: $value');
    }
  }
  return time;
}

/// Runs a model constructor, reporting rejected values as bad input.
T decode<T>(T Function() build) {
  try {
    return build();
  } on ArgumentError catch (error) {
    throw FormatException('Invalid value: $error');
  }
}
