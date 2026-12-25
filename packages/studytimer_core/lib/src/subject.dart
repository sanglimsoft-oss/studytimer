import 'json.dart';

/// Something that is studied, such as a course or a book.
final class Subject {
  /// Creates a subject. [color] is a 32-bit ARGB value.
  Subject({
    required this.id,
    required this.name,
    required this.color,
    this.archived = false,
  }) {
    if (id.isEmpty) throw ArgumentError.value(id, 'id');
    if (name.trim().isEmpty) throw ArgumentError.value(name, 'name');
    RangeError.checkValueInInterval(color, 0, 0xFFFFFFFF, 'color');
  }

  /// Reads a subject written by [toJson].
  factory Subject.fromJson(Object? json) {
    final map = readObject(json);
    return decode(
      () => Subject(
        id: read<String>(map, 'id'),
        name: read<String>(map, 'name'),
        color: read<int>(map, 'color'),
        archived: read<bool>(map, 'archived'),
      ),
    );
  }

  /// Stable identifier chosen by the caller.
  final String id;

  /// Display name.
  final String name;

  /// ARGB color.
  final int color;

  /// Whether the subject is hidden from pickers but kept for history.
  final bool archived;

  /// A copy with the given fields replaced.
  Subject copyWith({String? name, int? color, bool? archived}) => Subject(
        id: id,
        name: name ?? this.name,
        color: color ?? this.color,
        archived: archived ?? this.archived,
      );

  /// The JSON form of this subject.
  Map<String, Object?> toJson() => {
        'version': 1,
        'id': id,
        'name': name,
        'color': color,
        'archived': archived,
      };

  @override
  bool operator ==(Object other) =>
      other is Subject &&
      other.id == id &&
      other.name == name &&
      other.color == color &&
      other.archived == archived;

  @override
  int get hashCode => Object.hash(id, name, color, archived);
}
