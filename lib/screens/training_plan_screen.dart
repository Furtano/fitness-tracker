import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../l10n/app_localizations.dart';
import '../models/exercise.dart';
import '../models/training_plan.dart';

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

  void _toggleStep(int index) {
    final steps = [..._plan.steps];
    steps[index] = steps[index].copyWith(completed: !steps[index].completed);
    setState(() {
      _plan = _plan.copyWith(steps: steps);
      if (steps[index].completed && index < steps.length - 1) {
        _currentIndex = index + 1;
      } else {
        _currentIndex = index;
      }
    });
  }

  void _resetPlan() {
    setState(() {
      _plan = _plan.copyWith(
        steps: [
          for (final step in _plan.steps) step.copyWith(completed: false),
        ],
      );
      _currentIndex = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final completed = _plan.steps.where((step) => step.completed).length;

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
            Expanded(
              child: ListView.builder(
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
                    trailing: IconButton(
                      icon: Icon(
                        step.completed
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                      ),
                      onPressed: () => _toggleStep(index),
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
            onPressed: () => Navigator.pop(context, _plan),
            icon: const Icon(Icons.flag),
            label: Text(strings.finishTrainingPlan),
          ),
        ),
      ),
    );
  }
}
