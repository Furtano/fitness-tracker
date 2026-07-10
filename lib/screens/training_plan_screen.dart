import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../database/database_helper.dart';
import '../l10n/app_localizations.dart';
import '../models/exercise.dart';
import '../models/training_plan.dart';
import '../models/workout_entry.dart';

class TrainingPlanScreen extends StatefulWidget {
  const TrainingPlanScreen({super.key});

  @override
  State<TrainingPlanScreen> createState() => _TrainingPlanScreenState();
}

class _TrainingPlanScreenState extends State<TrainingPlanScreen> {
  final _db = DatabaseHelper();
  List<Exercise> _exercises = [];
  List<TrainingPlan> _plans = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final exercises = await _db.getExercises();
    final plans = await _db.getTrainingPlans();
    if (!mounted) return;
    setState(() {
      _exercises = exercises;
      _plans = plans;
    });
  }

  Future<void> _createPlan() async {
    if (_exercises.isEmpty) {
      final strings = AppLocalizations.of(context);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(strings.createExercisesFirst)));
      return;
    }

    final plan = await showDialog<TrainingPlan>(
      context: context,
      builder: (context) => _TrainingPlanDialog(exercises: _exercises),
    );
    if (plan == null) return;

    await _db.insertTrainingPlan(plan);
    await _loadData();
  }

  Future<void> _deletePlan(TrainingPlan plan) async {
    final id = plan.id;
    if (id == null) return;

    await _db.deleteTrainingPlan(id);
    await _loadData();
  }

  Future<void> _openPlan(TrainingPlan plan) async {
    final updated = await Navigator.push<TrainingPlan>(
      context,
      MaterialPageRoute(
        builder:
            (_) => TrainingPlanRouteScreen(plan: plan, exercises: _exercises),
      ),
    );
    if (updated == null) return;

    await _db.updateTrainingPlan(updated);
    await _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.trainingPlans),
        actions: const [LanguageMenuButton()],
      ),
      body:
          _plans.isEmpty
              ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    strings.emptyTrainingPlans,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                ),
              )
              : ListView.builder(
                itemCount: _plans.length,
                itemBuilder: (context, index) {
                  final plan = _plans[index];
                  final completed =
                      plan.steps.where((step) => step.completed).length;
                  return ListTile(
                    leading: CircleAvatar(child: Text('${index + 1}')),
                    title: Text(plan.name),
                    subtitle: Text(
                      strings.trainingPlanProgress(
                        completed,
                        plan.steps.length,
                      ),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _deletePlan(plan),
                    ),
                    onTap: () => _openPlan(plan),
                  );
                },
              ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createPlan,
        icon: const Icon(Icons.add),
        label: Text(strings.newTrainingPlan),
      ),
    );
  }
}

class _TrainingPlanDialog extends StatefulWidget {
  const _TrainingPlanDialog({required this.exercises});

  final List<Exercise> exercises;

  @override
  State<_TrainingPlanDialog> createState() => _TrainingPlanDialogState();
}

class _TrainingPlanDialogState extends State<_TrainingPlanDialog> {
  final _nameController = TextEditingController();
  final _selectedExerciseIds = <int>{};

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty || _selectedExerciseIds.isEmpty) return;

    final selectedExercises =
        widget.exercises
            .where((exercise) => _selectedExerciseIds.contains(exercise.id))
            .toList();
    final steps = [
      for (var i = 0; i < selectedExercises.length; i++)
        TrainingPlanStep(exerciseId: selectedExercises[i].id!, order: i),
    ];

    Navigator.pop(
      context,
      TrainingPlan(name: name, steps: steps, createdAt: DateTime.now()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);

    return AlertDialog(
      title: Text(strings.newTrainingPlan),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              autofocus: true,
              decoration: InputDecoration(hintText: strings.trainingPlanHint),
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children:
                    widget.exercises.map((exercise) {
                      final id = exercise.id;
                      if (id == null) return const SizedBox.shrink();
                      final selected = _selectedExerciseIds.contains(id);
                      return CheckboxListTile(
                        value: selected,
                        title: Text(
                          strings.exerciseName(
                            exercise.name,
                            defaultNameKey: exercise.defaultNameKey,
                          ),
                        ),
                        secondary: Icon(exercise.icon),
                        onChanged: (checked) {
                          setState(() {
                            if (checked == true) {
                              _selectedExerciseIds.add(id);
                            } else {
                              _selectedExerciseIds.remove(id);
                            }
                          });
                        },
                      );
                    }).toList(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(strings.cancel),
        ),
        FilledButton(
          onPressed:
              _nameController.text.trim().isNotEmpty &&
                      _selectedExerciseIds.isNotEmpty
                  ? _save
                  : null,
          child: Text(strings.save),
        ),
      ],
    );
  }
}

class TrainingPlanRouteScreen extends StatefulWidget {
  const TrainingPlanRouteScreen({
    super.key,
    required this.plan,
    required this.exercises,
  });

  final TrainingPlan plan;
  final List<Exercise> exercises;

  @override
  State<TrainingPlanRouteScreen> createState() =>
      _TrainingPlanRouteScreenState();
}

class _TrainingPlanRouteScreenState extends State<TrainingPlanRouteScreen> {
  late TrainingPlan _plan;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _plan = widget.plan;
    _currentIndex = _plan.steps.indexWhere((step) => !step.completed);
    if (_currentIndex == -1) _currentIndex = 0;
  }

  Exercise? _exerciseFor(int exerciseId) {
    for (final exercise in widget.exercises) {
      if (exercise.id == exerciseId) return exercise;
    }
    return null;
  }

  Future<void> _toggleStep(int index) async {
    final steps = [..._plan.steps];
    final step = steps[index];

    if (!step.completed) {
      final loggedWorkout = await _logWorkoutForStep(step);
      if (loggedWorkout == null) return;
      if (!mounted) return;

      steps[index] = step.copyWith(
        completed: true,
        completedAt: loggedWorkout.date,
        weight: loggedWorkout.weight,
        reps: loggedWorkout.reps,
      );
    } else {
      steps[index] = step.copyWith(
        completed: false,
        completedAt: null,
        weight: null,
        reps: null,
      );
    }

    setState(() {
      _plan = _plan.copyWith(steps: steps);
      if (steps[index].completed && index < steps.length - 1) {
        _currentIndex = index + 1;
      } else {
        _currentIndex = index;
      }
    });
  }

  Future<({DateTime date, int reps, double weight})?> _logWorkoutForStep(
    TrainingPlanStep step,
  ) async {
    final exercise = _exerciseFor(step.exerciseId);
    if (exercise == null) return null;

    final weightUnit = AppLocaleScope.of(context).weightUnit;
    final entries = await DatabaseHelper().getEntriesForExercise(
      step.exerciseId,
    );
    if (!mounted) return null;

    final result = await showDialog<(double, int)?>(
      context: context,
      builder:
          (ctx) => _TrainingPlanWorkoutEntryDialog(
            exercise: exercise,
            entries: entries,
            weightUnit: weightUnit,
            parseWeight: _parseWeight,
            parseReps: _parseReps,
          ),
    );

    if (result == null) return null;
    final (weight, reps) = result;
    final date = DateTime.now();
    await DatabaseHelper().insertWorkoutEntry(
      WorkoutEntry(
        exerciseId: step.exerciseId,
        weight: weight,
        reps: reps,
        date: date,
      ),
    );
    return (date: date, weight: weight, reps: reps);
  }

  double? _parseWeight(String value) {
    final normalized = value.trim().replaceAll(',', '.');
    return double.tryParse(normalized);
  }

  int? _parseReps(String value) {
    final normalized = value.trim();
    if (normalized.isEmpty) return null;
    final digitsOnly = normalized.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) return null;
    return int.tryParse(digitsOnly);
  }

  List<TrainingPlanStep> _renumberSteps(List<TrainingPlanStep> steps) {
    return [for (var i = 0; i < steps.length; i++) steps[i].copyWith(order: i)];
  }

  List<TrainingPlanStep> _resetSteps(List<TrainingPlanStep> steps) {
    return [
      for (final step in steps)
        step.copyWith(
          completed: false,
          completedAt: null,
          weight: null,
          reps: null,
        ),
    ];
  }

  int _nextOpenStepIndex(List<TrainingPlanStep> steps) {
    final index = steps.indexWhere((step) => !step.completed);
    return index == -1 ? 0 : index;
  }

  void _reorderSteps(int oldIndex, int newIndex) {
    final steps = [..._plan.steps];
    final moved = steps.removeAt(oldIndex);
    steps.insert(newIndex, moved);
    final orderedSteps = _renumberSteps(steps);

    setState(() {
      _plan = _plan.copyWith(steps: orderedSteps);
      _currentIndex = _nextOpenStepIndex(orderedSteps);
    });
  }

  void _resetPlan() {
    setState(() {
      _plan = _plan.copyWith(steps: _resetSteps(_plan.steps));
      _currentIndex = 0;
    });
  }

  void _archivePlan() {
    final completedRun = TrainingPlanRun(
      completedAt: DateTime.now(),
      steps: _renumberSteps(_plan.steps),
    );
    final archivedPlan = _plan.copyWith(
      steps: _resetSteps(_plan.steps),
      runs: [..._plan.runs, completedRun],
    );
    Navigator.pop(context, archivedPlan);
  }

  Widget _buildRunHistory(
    AppLocalizations strings,
    DateFormat dateFormat,
    WeightUnit weightUnit,
  ) {
    final runs = _plan.runs.reversed.toList();

    return ExpansionTile(
      leading: const Icon(Icons.history),
      title: Text(strings.trainingPlanRuns(_plan.runs.length)),
      children:
          runs.map((run) {
            return ExpansionTile(
              title: Text(
                strings.trainingPlanRun(dateFormat.format(run.completedAt)),
              ),
              children:
                  run.steps.map((step) {
                    final exercise = _exerciseFor(step.exerciseId);
                    final exerciseName =
                        exercise == null
                            ? strings.deletedExercise
                            : strings.exerciseName(
                              exercise.name,
                              defaultNameKey: exercise.defaultNameKey,
                            );
                    final stepDate = step.completedAt;
                    final stepWeight = step.weight;
                    final stepReps = step.reps;

                    return ListTile(
                      dense: true,
                      leading: Text('${step.order + 1}.'),
                      title: Text(exerciseName),
                      subtitle:
                          stepDate != null &&
                                  stepWeight != null &&
                                  stepReps != null
                              ? Text(
                                '${dateFormat.format(stepDate)} · ${strings.entryTitle(stepWeight, stepReps, weightUnit)}',
                              )
                              : null,
                    );
                  }).toList(),
            );
          }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final weightUnit = AppLocaleScope.of(context).weightUnit;
    final dateFormat = DateFormat('dd.MM.yyyy', strings.dateLocale);
    final completed = _plan.steps.where((step) => step.completed).length;
    final planCompleted =
        _plan.steps.isNotEmpty && completed == _plan.steps.length;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Navigator.pop(context, _plan);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_plan.name),
          actions: [
            IconButton(
              icon: const Icon(Icons.restart_alt),
              tooltip: strings.resetTrainingPlan,
              onPressed: _resetPlan,
            ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: LinearProgressIndicator(
                value: _plan.steps.isEmpty ? 0 : completed / _plan.steps.length,
                minHeight: 8,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            if (_plan.runs.isNotEmpty)
              _buildRunHistory(strings, dateFormat, weightUnit),
            Expanded(
              child: ReorderableListView.builder(
                buildDefaultDragHandles: false,
                onReorderItem: _reorderSteps,
                itemCount: _plan.steps.length,
                itemBuilder: (context, index) {
                  final step = _plan.steps[index];
                  final exercise = _exerciseFor(step.exerciseId);
                  final isCurrent = index == _currentIndex;
                  final exerciseName =
                      exercise == null
                          ? strings.deletedExercise
                          : strings.exerciseName(
                            exercise.name,
                            defaultNameKey: exercise.defaultNameKey,
                          );

                  return ListTile(
                    key: ValueKey(step.exerciseId),
                    leading: CircleAvatar(
                      backgroundColor:
                          step.completed
                              ? colorScheme.primary
                              : isCurrent
                              ? colorScheme.primaryContainer
                              : null,
                      foregroundColor:
                          step.completed
                              ? colorScheme.onPrimary
                              : isCurrent
                              ? colorScheme.onPrimaryContainer
                              : null,
                      child:
                          step.completed
                              ? const Icon(Icons.check)
                              : Text('${index + 1}'),
                    ),
                    title: Text(exerciseName),
                    subtitle: Text(
                      isCurrent
                          ? strings.currentTrainingStop
                          : strings.trainingStop(index + 1),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(
                            step.completed
                                ? Icons.check_circle
                                : Icons.radio_button_unchecked,
                          ),
                          onPressed: () => _toggleStep(index),
                        ),
                        ReorderableDragStartListener(
                          index: index,
                          child: const Padding(
                            padding: EdgeInsets.all(8),
                            child: Icon(Icons.drag_handle),
                          ),
                        ),
                      ],
                    ),
                    onTap: () => _toggleStep(index),
                  );
                },
              ),
            ),
          ],
        ),
        bottomNavigationBar: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            onPressed:
                planCompleted
                    ? _archivePlan
                    : () => Navigator.pop(context, _plan),
            icon: Icon(planCompleted ? Icons.archive_outlined : Icons.flag),
            label: Text(
              planCompleted
                  ? strings.archiveTrainingPlan
                  : strings.finishTrainingPlan,
            ),
          ),
        ),
      ),
    );
  }
}

class _TrainingPlanWorkoutEntryDialog extends StatefulWidget {
  const _TrainingPlanWorkoutEntryDialog({
    required this.exercise,
    required this.entries,
    required this.weightUnit,
    required this.parseWeight,
    required this.parseReps,
  });

  final Exercise exercise;
  final List<WorkoutEntry> entries;
  final WeightUnit weightUnit;
  final double? Function(String value) parseWeight;
  final int? Function(String value) parseReps;

  @override
  State<_TrainingPlanWorkoutEntryDialog> createState() =>
      _TrainingPlanWorkoutEntryDialogState();
}

class _TrainingPlanWorkoutEntryDialogState
    extends State<_TrainingPlanWorkoutEntryDialog> {
  late final TextEditingController _weightController;
  late final TextEditingController _repsController;

  @override
  void initState() {
    super.initState();
    _weightController = TextEditingController(text: _lastWeight);
    _repsController = TextEditingController(text: _lastReps);
  }

  String get _lastWeight =>
      widget.entries.isNotEmpty
          ? widget.weightUnit.formatStoredKg(widget.entries.last.weight)
          : '';

  String get _lastReps =>
      widget.entries.isNotEmpty ? widget.entries.last.reps.toString() : '';

  @override
  void dispose() {
    _weightController.dispose();
    _repsController.dispose();
    super.dispose();
  }

  void _save() {
    final strings = AppLocalizations.of(context);
    final displayWeight = widget.parseWeight(_weightController.text);
    final reps = widget.parseReps(_repsController.text);
    if (displayWeight != null &&
        displayWeight > 0 &&
        reps != null &&
        reps > 0) {
      Navigator.pop(context, (
        widget.weightUnit.toStoredKg(displayWeight),
        reps,
      ));
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(strings.invalidEntry)));
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);

    return AlertDialog(
      title: Text(
        strings.exerciseName(
          widget.exercise.name,
          defaultNameKey: widget.exercise.defaultNameKey,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _weightController,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: strings.weightLabel(widget.weightUnit),
              suffixText: widget.weightUnit.label,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _repsController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: strings.reps),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(strings.cancel),
        ),
        FilledButton(onPressed: _save, child: Text(strings.save)),
      ],
    );
  }
}
