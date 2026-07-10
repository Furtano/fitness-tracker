const _unset = Object();

class TrainingPlanStep {
  final int exerciseId;
  final int order;
  final bool completed;
  final DateTime? completedAt;
  final double? weight;
  final int? reps;

  const TrainingPlanStep({
    required this.exerciseId,
    required this.order,
    this.completed = false,
    this.completedAt,
    this.weight,
    this.reps,
  });

  TrainingPlanStep copyWith({
    int? order,
    bool? completed,
    Object? completedAt = _unset,
    Object? weight = _unset,
    Object? reps = _unset,
  }) {
    return TrainingPlanStep(
      exerciseId: exerciseId,
      order: order ?? this.order,
      completed: completed ?? this.completed,
      completedAt:
          completedAt == _unset ? this.completedAt : completedAt as DateTime?,
      weight: weight == _unset ? this.weight : weight as double?,
      reps: reps == _unset ? this.reps : reps as int?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'exerciseId': exerciseId,
      'order': order,
      'completed': completed,
      'completedAt': completedAt?.toIso8601String(),
      'weight': weight,
      'reps': reps,
    };
  }

  factory TrainingPlanStep.fromMap(Map<String, dynamic> map) {
    final rawExerciseId = map['exerciseId'];
    final rawOrder = map['order'];
    final rawWeight = map['weight'];
    final rawReps = map['reps'];

    return TrainingPlanStep(
      exerciseId:
          rawExerciseId is num
              ? rawExerciseId.toInt()
              : int.parse(rawExerciseId.toString()),
      order:
          rawOrder is num ? rawOrder.toInt() : int.parse(rawOrder.toString()),
      completed: map['completed'] == true,
      completedAt:
          map['completedAt'] == null
              ? null
              : DateTime.tryParse(map['completedAt'].toString()),
      weight:
          rawWeight is num
              ? rawWeight.toDouble()
              : (rawWeight == null
                  ? null
                  : double.tryParse(rawWeight.toString())),
      reps:
          rawReps is num
              ? rawReps.toInt()
              : (rawReps == null ? null : int.tryParse(rawReps.toString())),
    );
  }
}

class TrainingPlanRun {
  final DateTime completedAt;
  final List<TrainingPlanStep> steps;

  const TrainingPlanRun({required this.completedAt, required this.steps});

  Map<String, dynamic> toMap() {
    return {
      'completedAt': completedAt.toIso8601String(),
      'steps': steps.map((step) => step.toMap()).toList(),
    };
  }

  factory TrainingPlanRun.fromMap(Map<String, dynamic> map) {
    final rawSteps = map['steps'] as List? ?? const [];

    return TrainingPlanRun(
      completedAt: DateTime.parse(map['completedAt'].toString()),
      steps:
          rawSteps
              .map(
                (item) => TrainingPlanStep.fromMap(
                  Map<String, dynamic>.from(item as Map),
                ),
              )
              .toList()
            ..sort((a, b) => a.order.compareTo(b.order)),
    );
  }
}

class TrainingPlan {
  final int? id;
  final String name;
  final List<TrainingPlanStep> steps;
  final List<TrainingPlanRun> runs;
  final DateTime createdAt;

  const TrainingPlan({
    this.id,
    required this.name,
    required this.steps,
    this.runs = const [],
    required this.createdAt,
  });

  TrainingPlan copyWith({
    int? id,
    String? name,
    List<TrainingPlanStep>? steps,
    List<TrainingPlanRun>? runs,
    DateTime? createdAt,
  }) {
    return TrainingPlan(
      id: id ?? this.id,
      name: name ?? this.name,
      steps: steps ?? this.steps,
      runs: runs ?? this.runs,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'name': name,
      'steps': steps.map((step) => step.toMap()).toList(),
      'runs': runs.map((run) => run.toMap()).toList(),
      'createdAt': createdAt.toIso8601String(),
    };
    if (id != null) map['id'] = id;
    return map;
  }

  factory TrainingPlan.fromMap(Map<String, dynamic> map) {
    final rawId = map['id'];
    final rawSteps = map['steps'] as List? ?? const [];
    final rawRuns = map['runs'] as List? ?? const [];

    return TrainingPlan(
      id:
          rawId is num
              ? rawId.toInt()
              : (rawId is String ? int.tryParse(rawId) : null),
      name: map['name'] as String,
      steps:
          rawSteps
              .map(
                (item) => TrainingPlanStep.fromMap(
                  Map<String, dynamic>.from(item as Map),
                ),
              )
              .toList()
            ..sort((a, b) => a.order.compareTo(b.order)),
      runs:
          rawRuns
              .map(
                (item) => TrainingPlanRun.fromMap(
                  Map<String, dynamic>.from(item as Map),
                ),
              )
              .toList()
            ..sort((a, b) => a.completedAt.compareTo(b.completedAt)),
      createdAt: DateTime.parse(map['createdAt'].toString()),
    );
  }
}
