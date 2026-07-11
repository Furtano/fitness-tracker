import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../l10n/app_localizations.dart';
import '../models/exercise.dart';
import '../services/export_service.dart';
import 'exercise_detail_screen.dart';

class ExerciseListScreen extends StatefulWidget {
  const ExerciseListScreen({super.key});

  @override
  State<ExerciseListScreen> createState() => _ExerciseListScreenState();
}

class _ExerciseListScreenState extends State<ExerciseListScreen> {
  final _db = DatabaseHelper();
  List<Exercise> _exercises = [];

  @override
  void initState() {
    super.initState();
    _loadExercises();
  }

  Future<void> _loadExercises() async {
    final exercises = await _db.getExercises();
    if (!mounted) return;
    setState(() => _exercises = exercises);
  }

  Future<void> _addExercise() async {
    final strings = AppLocalizations.of(context);
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Text(strings.newExercise),
            content: TextField(
              controller: controller,
              autofocus: true,
              decoration: InputDecoration(hintText: strings.exerciseHint),
              textCapitalization: TextCapitalization.sentences,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(strings.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, controller.text.trim()),
                child: Text(strings.save),
              ),
            ],
          ),
    );

    if (name != null && name.isNotEmpty) {
      await _db.insertExercise(Exercise(name: name));
      await _loadExercises();
    }
  }

  Future<void> _deleteExercise(Exercise exercise) async {
    final strings = AppLocalizations.of(context);
    final exerciseName = strings.exerciseName(
      exercise.name,
      defaultNameKey: exercise.defaultNameKey,
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Text(strings.deleteQuestion),
            content: Text(strings.deleteExerciseMessage(exerciseName)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(strings.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: FilledButton.styleFrom(backgroundColor: Colors.red),
                child: Text(strings.delete),
              ),
            ],
          ),
    );

    if (!mounted) return;

    if (confirmed == true) {
      final index = _exercises.indexWhere((e) => e.id == exercise.id);
      if (index >= 0) {
        setState(() => _exercises.removeAt(index));
      }

      var undone = false;
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      await messenger
          .showSnackBar(
            SnackBar(
              content: Text(strings.exerciseDeleted(exerciseName)),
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
        if (index >= 0 && index <= _exercises.length) {
          setState(() => _exercises.insert(index, exercise));
        } else {
          await _loadExercises();
        }
        return;
      }

      final id = exercise.id;
      if (id != null) {
        await _db.deleteExercise(id);
      }
      await _loadExercises();
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);

    return Scaffold(
      appBar: FitnessTrackerAppBar(
        title: strings.exercises,
        itemCount: _exercises.length,
      ),
      body: ValueListenableBuilder<bool>(
        valueListenable: _db.isOnline,
        builder: (context, online, _) {
          return ValueListenableBuilder<int>(
            valueListenable: _db.pendingCount,
            builder: (context, pending, child) {
              final showSyncBanner = !online || pending > 0;
              return Column(
                children: [
                  if (showSyncBanner)
                    MaterialBanner(
                      content: Text(
                        online
                            ? strings.pendingSync(pending)
                            : strings.offlineMode,
                      ),
                      leading: Icon(
                        online ? Icons.sync_problem : Icons.cloud_off,
                      ),
                      actions: [
                        if (pending > 0)
                          TextButton(
                            onPressed: () async {
                              await _db.syncPending();
                              await _loadExercises();
                            },
                            child: Text(strings.syncNow),
                          ),
                        TextButton(
                          onPressed: _loadExercises,
                          child: Text(strings.refresh),
                        ),
                      ],
                    ),
                  Expanded(
                    child:
                        _exercises.isEmpty
                            ? Center(
                              child: Text(
                                strings.emptyExercises,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey,
                                ),
                              ),
                            )
                            : ListView.builder(
                              itemCount: _exercises.length,
                              itemBuilder: (context, index) {
                                final exercise = _exercises[index];
                                final exerciseName = strings.exerciseName(
                                  exercise.name,
                                  defaultNameKey: exercise.defaultNameKey,
                                );
                                return ListTile(
                                  leading: CircleAvatar(
                                    child: Icon(exercise.icon),
                                  ),
                                  title: Text(exerciseName),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () => _deleteExercise(exercise),
                                  ),
                                  onTap: () async {
                                    await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder:
                                            (_) => ExerciseDetailScreen(
                                              exercise: exercise,
                                            ),
                                      ),
                                    );
                                    _loadExercises();
                                  },
                                );
                              },
                            ),
                  ),
                ],
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addExercise,
        child: const Icon(Icons.add),
      ),
    );
  }
}

class FitnessTrackerAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  const FitnessTrackerAppBar({
    super.key,
    required this.title,
    required this.itemCount,
    this.additionalActions = const [],
  });

  final String title;
  final int itemCount;
  final List<Widget> additionalActions;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final weightUnit = AppLocaleScope.of(context).weightUnit;
    final db = DatabaseHelper();

    return AppBar(
      title: Row(
        children: [
          Flexible(
            child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          const SizedBox(width: 8),
          Text(
            '${db.serverStorageEnabled ? strings.server : strings.local}:$itemCount',
            style: const TextStyle(fontSize: 11, color: Colors.grey),
          ),
          const SizedBox(width: 8),
          ValueListenableBuilder<bool>(
            valueListenable: db.isOnline,
            builder:
                (context, online, child) => ValueListenableBuilder<int>(
                  valueListenable: db.pendingCount,
                  builder: (context, pending, child) {
                    if (online && pending == 0) {
                      return const SizedBox.shrink();
                    }
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: online ? Colors.orange : Colors.red.shade400,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        online ? '↑$pending' : 'Offline',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.white,
                        ),
                      ),
                    );
                  },
                ),
          ),
        ],
      ),
      actions: [
        const ThemeMenuButton(),
        const WeightUnitMenuButton(),
        const LanguageMenuButton(),
        IconButton(
          icon: const Icon(Icons.ios_share),
          tooltip: strings.exportAll,
          onPressed: () => ExportService.exportAll(weightUnit),
        ),
        if (db.serverStorageEnabled)
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: strings.logout,
            onPressed: () => db.logout(),
          ),
        ...additionalActions,
      ],
    );
  }
}
