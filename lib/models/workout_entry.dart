class WorkoutEntry {
  final int? id;
  final int exerciseId;
  final double weight;
  final int reps;
  final DateTime date;

  WorkoutEntry({
    this.id,
    required this.exerciseId,
    required this.weight,
    required this.reps,
    required this.date,
  });

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'exerciseId': exerciseId,
      'weight': weight,
      'reps': reps,
      'date': date.toIso8601String(),
    };
    if (id != null) map['id'] = id;
    return map;
  }

  factory WorkoutEntry.fromMap(Map<String, dynamic> map) {
    final rawId = map['id'];
    final rawExerciseId = map['exerciseId'];
    final rawWeight = map['weight'];
    final rawReps = map['reps'];

    return WorkoutEntry(
      id: rawId is num
          ? rawId.toInt()
          : (rawId is String ? int.tryParse(rawId) : null),
      exerciseId: rawExerciseId is num
          ? rawExerciseId.toInt()
          : _parseIntLike(rawExerciseId),
      weight: rawWeight is num
          ? rawWeight.toDouble()
          : double.parse(rawWeight.toString()),
      reps: rawReps is num
          ? rawReps.toInt()
          : (_tryParseIntLike(rawReps) ?? 0),
      date: DateTime.parse(map['date'].toString()),
    );
  }

  static int _parseIntLike(Object? value) {
    final parsed = _tryParseIntLike(value);
    if (parsed == null) {
      throw FormatException('Cannot parse int from "$value"');
    }
    return parsed;
  }

  static int? _tryParseIntLike(Object? value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();

    final s = value.toString().trim();
    if (s.isEmpty) return null;
    final direct = int.tryParse(s);
    if (direct != null) return direct;
    final asDouble = double.tryParse(s.replaceAll(',', '.'));
    if (asDouble != null) return asDouble.toInt();
    return null;
  }
}
