import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../database/database_helper.dart';
import '../l10n/app_localizations.dart';
import '../models/exercise.dart';
import '../models/training_plan.dart';
import '../models/workout_entry.dart';
import 'exercise_list_screen.dart';

const _appLogoAsset = 'web/icons/Icon-512.png';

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
      appBar: FitnessTrackerAppBar(
        title: strings.trainingPlans,
        itemCount: _plans.length,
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

  Future<void> _archivePlan() async {
    final completedRun = TrainingPlanRun(
      completedAt: DateTime.now(),
      steps: _renumberSteps(_plan.steps),
    );
    final archivedPlan = _plan.copyWith(
      steps: _resetSteps(_plan.steps),
      runs: [..._plan.runs, completedRun],
    );
    await _showCompletedPlanShareDialog(completedRun);
    if (!mounted) return;
    Navigator.pop(context, archivedPlan);
  }

  Future<void> _showCompletedPlanShareDialog(TrainingPlanRun run) async {
    final shareCardKey = GlobalKey();

    await precacheImage(const AssetImage(_appLogoAsset), context);
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final strings = AppLocalizations.of(dialogContext);
        final screenWidth = MediaQuery.sizeOf(dialogContext).width;
        final cardWidth = math.min(320.0, math.max(240.0, screenWidth - 96));

        return AlertDialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 24,
          ),
          contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          title: Text(strings.trainingPlanCompletedTitle),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RepaintBoundary(
                  key: shareCardKey,
                  child: _TrainingPlanShareCard(
                    width: cardWidth,
                    plan: _plan,
                    run: run,
                    exercises: widget.exercises,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  strings.trainingPlanCompletedMessage,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          actionsOverflowDirection: VerticalDirection.down,
          actionsOverflowAlignment: OverflowBarAlignment.end,
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(strings.done),
            ),
            FilledButton.icon(
              onPressed:
                  () =>
                      _shareCompletedRun(shareCardKey: shareCardKey, run: run),
              icon: const Icon(Icons.camera_alt_outlined),
              label: Text(
                strings.shareOnInstagram,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _shareCompletedRun({
    required GlobalKey shareCardKey,
    required TrainingPlanRun run,
  }) async {
    await WidgetsBinding.instance.endOfFrame;

    final boundary =
        shareCardKey.currentContext?.findRenderObject()
            as RenderRepaintBoundary?;
    if (boundary == null) return;

    final image = await boundary.toImage(pixelRatio: 3);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    final bytes = byteData?.buffer.asUint8List();
    if (bytes == null) return;
    if (!mounted) return;

    final strings = AppLocalizations.of(context);
    final fileName =
        'training-${_plan.name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-')}.png';

    await SharePlus.instance.share(
      ShareParams(
        title: strings.shareTrainingPlan,
        text: _buildShareCaption(run),
        files: [XFile.fromData(bytes, mimeType: 'image/png', name: fileName)],
        fileNameOverrides: [fileName],
      ),
    );
  }

  String _buildShareCaption(TrainingPlanRun run) {
    final strings = AppLocalizations.of(context);
    final weightUnit = AppLocaleScope.of(context).weightUnit;
    final stats = _TrainingPlanRunStats.from(run, weightUnit);

    return strings.trainingPlanShareCaption(
      _plan.name,
      stats.exerciseCount,
      stats.totalReps,
      stats.formattedVolume,
      weightUnit.label,
    );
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
        appBar: FitnessTrackerAppBar(
          title: _plan.name,
          itemCount: _plan.steps.length,
          additionalActions: [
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

                  return _TrainingRouteStepTile(
                    key: ValueKey(step.exerciseId),
                    stepNumber: index + 1,
                    exerciseName: exerciseName,
                    statusText:
                        isCurrent
                            ? strings.currentTrainingStop
                            : strings.trainingStop(index + 1),
                    isCompleted: step.completed,
                    isCurrent: isCurrent,
                    isFirst: index == 0,
                    isLast: index == _plan.steps.length - 1,
                    onToggle: () => _toggleStep(index),
                    dragHandle: ReorderableDragStartListener(
                      index: index,
                      child: const Padding(
                        padding: EdgeInsets.all(8),
                        child: Icon(Icons.drag_handle),
                      ),
                    ),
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

class _TrainingRouteStepTile extends StatelessWidget {
  const _TrainingRouteStepTile({
    super.key,
    required this.stepNumber,
    required this.exerciseName,
    required this.statusText,
    required this.isCompleted,
    required this.isCurrent,
    required this.isFirst,
    required this.isLast,
    required this.onToggle,
    required this.dragHandle,
  });

  final int stepNumber;
  final String exerciseName;
  final String statusText;
  final bool isCompleted;
  final bool isCurrent;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onToggle;
  final Widget dragHandle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final markerColor =
      isCompleted
        ? Colors.black
        : isCurrent
        ? colorScheme.primary
        : colorScheme.outlineVariant;
    final roadColor = colorScheme.outlineVariant.withValues(alpha: 0.7);
    final tileColor =
      isCompleted
        ? Colors.black.withValues(alpha: 0.82)
        : isCurrent
        ? colorScheme.primaryContainer.withValues(alpha: 0.72)
        : colorScheme.surfaceContainerHighest.withValues(alpha: 0.44);
    final borderColor =
      isCompleted
        ? Colors.black
        : isCurrent
        ? colorScheme.primary
        : colorScheme.outlineVariant;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onToggle,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: tileColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: borderColor, width: isCurrent ? 2 : 1),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 72,
                height: 88,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      top: isFirst ? 44 : 0,
                      bottom: isLast ? 44 : 0,
                      child: Container(
                        width: 12,
                        decoration: BoxDecoration(
                          color: roadColor,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: markerColor,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: colorScheme.surface,
                          width: 3,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          '$stepNumber',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color:
                                isCompleted
                                  ? Colors.white
                                    : isCurrent
                                    ? colorScheme.onPrimary
                                    : colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        exerciseName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight:
                              isCurrent ? FontWeight.w800 : FontWeight.w600,
                          color:
                              isCompleted
                                  ? Colors.white
                                  : isCurrent
                                  ? colorScheme.onPrimaryContainer
                                  : colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        statusText,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color:
                              isCompleted
                                  ? Colors.white.withValues(alpha: 0.78)
                                  : isCurrent
                                  ? colorScheme.onPrimaryContainer
                                  : colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: Icon(
                        isCompleted
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                      ),
                      color: isCompleted ? Colors.white : null,
                      onPressed: onToggle,
                    ),
                    IconTheme.merge(
                      data: IconThemeData(
                        color: isCompleted ? Colors.white : null,
                      ),
                      child: dragHandle,
                    ),
                  ],
                ),
              ),
            ],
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

class _TrainingPlanRunStats {
  const _TrainingPlanRunStats({
    required this.exerciseCount,
    required this.totalReps,
    required this.formattedVolume,
  });

  final int exerciseCount;
  final int totalReps;
  final String formattedVolume;

  factory _TrainingPlanRunStats.from(
    TrainingPlanRun run,
    WeightUnit weightUnit,
  ) {
    final totalReps = run.steps.fold<int>(
      0,
      (sum, step) => sum + (step.reps ?? 0),
    );
    final totalVolumeKg = run.steps.fold<double>(
      0,
      (sum, step) => sum + ((step.weight ?? 0) * (step.reps ?? 0)),
    );

    return _TrainingPlanRunStats(
      exerciseCount: run.steps.length,
      totalReps: totalReps,
      formattedVolume: weightUnit
          .fromStoredKg(totalVolumeKg)
          .toStringAsFixed(0),
    );
  }
}

class _TrainingPlanShareCard extends StatelessWidget {
  const _TrainingPlanShareCard({
    required this.width,
    required this.plan,
    required this.run,
    required this.exercises,
  });

  final double width;
  final TrainingPlan plan;
  final TrainingPlanRun run;
  final List<Exercise> exercises;

  Exercise? _exerciseFor(int exerciseId) {
    for (final exercise in exercises) {
      if (exercise.id == exerciseId) return exercise;
    }
    return null;
  }

  List<Color> _gradientColors(Color seedColor) {
    final hsl = HSLColor.fromColor(seedColor);
    return [
      hsl.withLightness(0.14).withSaturation(0.58).toColor(),
      hsl.withLightness(0.34).withSaturation(0.68).toColor(),
      hsl.withHue((hsl.hue + 36) % 360).withLightness(0.68).toColor(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final appScope = AppLocaleScope.of(context);
    final weightUnit = appScope.weightUnit;
    final stats = _TrainingPlanRunStats.from(run, weightUnit);
    final dateFormat = DateFormat('dd.MM.yyyy', strings.dateLocale);
    final colorScheme = Theme.of(context).colorScheme;
    final topSteps = run.steps.take(4).toList();
    final gradientColors = _gradientColors(appScope.theme.seedColor);

    return Material(
      color: Colors.transparent,
      child: Container(
        width: width,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gradientColors,
          ),
          boxShadow: const [
            BoxShadow(
              blurRadius: 26,
              offset: Offset(0, 14),
              color: Color(0x33000000),
            ),
          ],
        ),
        child: DefaultTextStyle(
          style: const TextStyle(color: Colors.white),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.asset(
                              _appLogoAsset,
                              fit: BoxFit.cover,
                              errorBuilder:
                                  (context, error, stackTrace) => const Icon(
                                    Icons.fitness_center,
                                    color: Colors.white,
                                  ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'fitness-tracker',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    dateFormat.format(run.completedAt),
                    maxLines: 1,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.78),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              Text(
                strings.trainingPlanShareHeadline,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                plan.name,
                style: const TextStyle(
                  fontSize: 34,
                  height: 1.02,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                strings.trainingPlanShareSubtitle,
                style: TextStyle(
                  fontSize: 15,
                  color: Colors.white.withValues(alpha: 0.82),
                ),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.22),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _TrainingPlanShareStat(
                        value: '${stats.exerciseCount}',
                        label: strings.exercises,
                      ),
                    ),
                    Expanded(
                      child: _TrainingPlanShareStat(
                        value: '${stats.totalReps}',
                        label: strings.reps,
                      ),
                    ),
                    Expanded(
                      child: _TrainingPlanShareStat(
                        value: stats.formattedVolume,
                        label: weightUnit.label,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              ...topSteps.map((step) {
                final exercise = _exerciseFor(step.exerciseId);
                final name =
                    exercise == null
                        ? strings.deletedExercise
                        : strings.exerciseName(
                          exercise.name,
                          defaultNameKey: exercise.defaultNameKey,
                        );
                final weight = step.weight;
                final reps = step.reps;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Icon(
                        Icons.check_circle,
                        size: 18,
                        color: colorScheme.primaryContainer,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      if (weight != null && reps != null)
                        Flexible(
                          child: Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: Text(
                              strings.entryTitle(weight, reps, weightUnit),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.end,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.8),
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 10),
              Text(
                strings.trainingPlanShareSummary(
                  stats.exerciseCount,
                  stats.totalReps,
                  stats.formattedVolume,
                  weightUnit.label,
                ),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrainingPlanShareStat extends StatelessWidget {
  const _TrainingPlanShareStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11,
            color: Colors.white.withValues(alpha: 0.72),
          ),
        ),
      ],
    );
  }
}
