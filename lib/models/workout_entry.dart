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
    return WorkoutEntry(
      id: map['id'] as int?,
      exerciseId: map['exerciseId'] as int,
      weight: (map['weight'] as num).toDouble(),
      reps: (map['reps'] as num?)?.toInt() ?? 0,
      date: DateTime.parse(map['date'] as String),
    );
  }
}
