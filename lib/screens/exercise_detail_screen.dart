import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database/database_helper.dart';
import '../l10n/app_localizations.dart';
import '../models/exercise.dart';
import '../models/workout_entry.dart';
import '../widgets/weight_chart.dart';
import '../services/export_service.dart';
import '../services/pr_service.dart';
import 'exercise_list_screen.dart';

class ExerciseDetailScreen extends StatefulWidget {
  final Exercise exercise;

  const ExerciseDetailScreen({super.key, required this.exercise});

  @override
  State<ExerciseDetailScreen> createState() => _ExerciseDetailScreenState();
}

class _ExerciseDetailScreenState extends State<ExerciseDetailScreen> {
  final _db = DatabaseHelper();
  List<WorkoutEntry> _entries = [];
  late final ConfettiController _confetti;

  @override
  void initState() {
    super.initState();
    _confetti = ConfettiController(duration: const Duration(seconds: 4));
    _loadEntries();
  }

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  Future<void> _loadEntries() async {
    final entries = await _db.getEntriesForExercise(widget.exercise.id!);
    if (!mounted) return;
    setState(() => _entries = entries);
  }

  Future<void> _addEntry() async {
    final strings = AppLocalizations.of(context);
    final weightUnit = AppLocaleScope.of(context).weightUnit;
    final dateFormat = DateFormat('dd.MM.yyyy', strings.dateLocale);
    // Pre-fill with last entry's values
    final lastWeight =
        _entries.isNotEmpty
            ? weightUnit.formatStoredKg(_entries.last.weight)
            : '';
    final lastReps = _entries.isNotEmpty ? _entries.last.reps.toString() : '';
    final weightController = TextEditingController(text: lastWeight);
    final repsController = TextEditingController(text: lastReps);
    var selectedDate = DateTime.now();

    final result = await showDialog<(double, int, DateTime)?>(
      context: context,
      builder:
          (ctx) => StatefulBuilder(
            builder:
                (ctx, setDialogState) => AlertDialog(
                  title: Text(strings.addTraining),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: weightController,
                        autofocus: true,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: strings.weightLabel(weightUnit),
                          suffixText: weightUnit.label,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: repsController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(labelText: strings.reps),
                      ),
                      const SizedBox(height: 16),
                      InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: selectedDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now(),
                          );
                          if (picked != null) {
                            setDialogState(() => selectedDate = picked);
                          }
                        },
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: null,
                            suffixIcon: Icon(Icons.calendar_today),
                          ).copyWith(labelText: strings.date),
                          child: Text(dateFormat.format(selectedDate)),
                        ),
                      ),
                    ],
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(strings.cancel),
                    ),
                    FilledButton(
                      onPressed: () {
                        final displayWeight = _parseWeight(
                          weightController.text,
                        );
                        final reps = _parseReps(repsController.text);
                        if (displayWeight != null &&
                            displayWeight > 0 &&
                            reps != null &&
                            reps > 0) {
                          Navigator.pop(ctx, (
                            weightUnit.toStoredKg(displayWeight),
                            reps,
                            selectedDate,
                          ));
                          return;
                        }

                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(content: Text(strings.invalidEntry)),
                        );
                      },
                      child: Text(strings.save),
                    ),
                  ],
                ),
          ),
    );

    if (result != null) {
      final (weight, reps, date) = result;
      final newEntry = WorkoutEntry(
        exerciseId: widget.exercise.id!,
        weight: weight,
        reps: reps,
        date: date,
      );

      // PR-Check vor dem Speichern (gegen bestehende Einträge)
      final prs = PrService.checkForPr(newEntry, _entries);

      await _db.insertWorkoutEntry(newEntry);
      await _loadEntries();

      if (prs.isNotEmpty && mounted) {
        _confetti.play();
        _showPrDialog(prs);
      }
    }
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

  void _showPrDialog(List<PersonalRecord> prs) {
    final strings = AppLocalizations.of(context);
    final weightUnit = AppLocaleScope.of(context).weightUnit;
    showDialog(
      context: context,
      builder:
          (ctx) => AlertDialog(
            icon: const Text('🏆', style: TextStyle(fontSize: 48)),
            title: Text(strings.personalRecord),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children:
                  prs
                      .map(
                        (pr) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Column(
                            children: [
                              Text(
                                pr.type == PrType.weight
                                    ? strings.newWeightRecord
                                    : strings.newVolumeRecord,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                strings.recordDetail(
                                  pr.newValue,
                                  pr.oldValue,
                                  volume: pr.type == PrType.volume,
                                  unit: weightUnit,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(strings.keepGoing),
              ),
            ],
          ),
    );
  }

  Future<void> _deleteEntry(WorkoutEntry entry) async {
    final strings = AppLocalizations.of(context);
    final weightUnit = AppLocaleScope.of(context).weightUnit;
    final index = _entries.indexWhere((e) => e.id == entry.id);
    if (index >= 0) {
      setState(() => _entries.removeAt(index));
    }

    var undone = false;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    await messenger
        .showSnackBar(
          SnackBar(
            content: Text(
              strings.entryDeleted(entry.weight, entry.reps, weightUnit),
            ),
            duration: const Duration(seconds: 4),
            action: SnackBarAction(
              label: strings.undo,
              onPressed: () => undone = true,
            ),
          ),
        )
        .closed;

    if (!mounted) return;
    if (undone) {
      if (index >= 0 && index <= _entries.length) {
        setState(() => _entries.insert(index, entry));
      } else {
        await _loadEntries();
      }
      return;
    }

    final id = entry.id;
    if (id != null) {
      await _db.deleteWorkoutEntry(id, exerciseId: widget.exercise.id!);
    }
    await _loadEntries();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final weightUnit = AppLocaleScope.of(context).weightUnit;
    final dateFormat = DateFormat('dd.MM.yyyy', strings.dateLocale);
    final exerciseName = strings.exerciseName(
      widget.exercise.name,
      defaultNameKey: widget.exercise.defaultNameKey,
    );

    return Scaffold(
      appBar: FitnessTrackerAppBar(
        title: exerciseName,
        itemCount: _entries.length,
        additionalActions: [
          if (_entries.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.ios_share),
              tooltip: strings.exportCsv,
              onPressed:
                  () => ExportService.exportExercise(
                    widget.exercise,
                    _entries,
                    weightUnit,
                  ),
            ),
        ],
      ),
      body: Stack(
        children: [
          _entries.isEmpty
              ? Center(
                child: Text(
                  strings.emptyEntries,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16, color: Colors.grey),
                ),
              )
              : Column(
                children: [
                  if (_entries.length >= 2)
                    SizedBox(
                      height: 250,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: WeightChart(entries: _entries, unit: weightUnit),
                      ),
                    ),
                  if (_entries.length >= 2) const Divider(),
                  Expanded(
                    child: ListView.builder(
                      itemCount: _entries.length,
                      itemBuilder: (context, index) {
                        final entry = _entries[_entries.length - 1 - index];
                        final isPr = PrService.isWeightPr(entry, _entries);
                        return Dismissible(
                          key: ValueKey(entry.id),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            color: Colors.red,
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 16),
                            child: const Icon(
                              Icons.delete,
                              color: Colors.white,
                            ),
                          ),
                          onDismissed: (_) => _deleteEntry(entry),
                          child: ListTile(
                            title: Row(
                              children: [
                                Text(
                                  strings.entryTitle(
                                    entry.weight,
                                    entry.reps,
                                    weightUnit,
                                  ),
                                ),
                                if (isPr) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.amber,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Text(
                                      'PR',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            subtitle: Text(dateFormat.format(entry.date)),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _deleteEntry(entry),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confetti,
              blastDirectionality: BlastDirectionality.explosive,
              shouldLoop: false,
              numberOfParticles: 40,
              maxBlastForce: 60,
              minBlastForce: 20,
              emissionFrequency: 0.08,
              gravity: 0.15,
              colors: const [
                Colors.amber,
                Colors.orange,
                Colors.red,
                Colors.teal,
                Colors.yellow,
                Colors.pink,
                Colors.purple,
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addEntry,
        child: const Icon(Icons.add),
      ),
    );
  }
}
