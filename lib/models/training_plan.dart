class TrainingPlanStep {
  final int exerciseId;
  final int order;
  final bool completed;

  const TrainingPlanStep({
    required this.exerciseId,
    required this.order,
    this.completed = false,
  });

  TrainingPlanStep copyWith({bool? completed}) {
    return TrainingPlanStep(
      exerciseId: exerciseId,
      order: order,
      completed: completed ?? this.completed,
    );
  }

  Map<String, dynamic> toMap() {
    return {'exerciseId': exerciseId, 'order': order, 'completed': completed};
  }

  factory TrainingPlanStep.fromMap(Map<String, dynamic> map) {
    final rawExerciseId = map['exerciseId'];
    final rawOrder = map['order'];

    return TrainingPlanStep(
      exerciseId:
          rawExerciseId is num
              ? rawExerciseId.toInt()
              : int.parse(rawExerciseId.toString()),
      order:
          rawOrder is num ? rawOrder.toInt() : int.parse(rawOrder.toString()),
      completed: map['completed'] == true,
    );
  }
}

class TrainingPlan {
  final int? id;
  final String name;
  final List<TrainingPlanStep> steps;
  final DateTime createdAt;

  const TrainingPlan({
    this.id,
    required this.name,
    required this.steps,
    required this.createdAt,
  });

  TrainingPlan copyWith({
    int? id,
    String? name,
    List<TrainingPlanStep>? steps,
    DateTime? createdAt,
  }) {
    return TrainingPlan(
      id: id ?? this.id,
      name: name ?? this.name,
      steps: steps ?? this.steps,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'name': name,
      'steps': steps.map((step) => step.toMap()).toList(),
      'createdAt': createdAt.toIso8601String(),
    };
    if (id != null) map['id'] = id;
    return map;
  }

  factory TrainingPlan.fromMap(Map<String, dynamic> map) {
    final rawId = map['id'];
    final rawSteps = map['steps'] as List? ?? const [];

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
      createdAt: DateTime.parse(map['createdAt'].toString()),
    );
  }
}
