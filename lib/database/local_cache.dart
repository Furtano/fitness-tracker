import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/exercise.dart';
import '../models/workout_entry.dart';

/// Lokaler Cache für Offline-Betrieb. Speichert in SharedPreferences.
class LocalCache {
  static final LocalCache _instance = LocalCache._internal();
  factory LocalCache() => _instance;

  LocalCache._internal();

  static const _exercisesKey = 'cached_exercises';
  static const _entriesPrefix = 'cached_entries_';
  static const _trainingDaysKey = 'cached_training_days';
  static const _pendingOpsKey = 'pending_operations';
  static const _nextLocalIdKey = 'next_local_id';
  static const _defaultExercisesSeedVersionKey =
      'default_exercises_seed_version';
  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();

  Future<void> _verifySave(String key) async {
    // Aggressive retry: wait up to 1000ms for data to flush to disk
    for (int i = 0; i < 10; i++) {
      await Future.delayed(Duration(milliseconds: 50 + i * 50));
      final stored = await _prefs.getString(key);
      if (stored != null) {
        return; // Verified - data is on disk
      }
    }
  }

  void debugPrint(String message) {
    // Using print() instead of dart:developer to avoid imports
    print('[LocalCache] $message');
  }

  // --- Exercises ---

  Future<void> saveExercises(List<Exercise> exercises) async {
    final json = exercises.map((e) => e.toMap()).toList();
    await _prefs.setString(_exercisesKey, jsonEncode(json));
    await _verifySave(_exercisesKey);
  }

  Future<List<Exercise>> getExercises() async {
    final raw = await _prefs.getString(_exercisesKey);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List;
      final parsed = <Exercise>[];
      var changed = false;
      for (final item in list) {
        try {
          parsed.add(Exercise.fromMap(Map<String, dynamic>.from(item as Map)));
        } catch (_) {
          changed = true;
        }
      }
      if (changed) {
        await saveExercises(parsed);
      }
      return parsed;
    } catch (_) {
      await _prefs.remove(_exercisesKey);
      return [];
    }
  }

  Future<void> addExercise(Exercise exercise) async {
    final exercises = await getExercises();
    exercises.add(exercise);
    await saveExercises(exercises);
  }

  Future<int> getDefaultExercisesSeedVersion() async {
    return await _prefs.getInt(_defaultExercisesSeedVersionKey) ?? 0;
  }

  Future<void> markDefaultExercisesSeedVersion(int version) async {
    await _prefs.setInt(_defaultExercisesSeedVersionKey, version);
  }

  Future<void> removeExercise(int id) async {
    final exercises = await getExercises();
    exercises.removeWhere((e) => e.id == id);
    await saveExercises(exercises);
    // Auch zugehörige Einträge löschen
    await _prefs.remove('$_entriesPrefix$id');
  }

  // --- Entries ---

  Future<void> saveEntries(int exerciseId, List<WorkoutEntry> entries) async {
    final json = entries.map((e) => e.toMap()).toList();
    await _prefs.setString('$_entriesPrefix$exerciseId', jsonEncode(json));
    await _verifySave('$_entriesPrefix$exerciseId');
  }

  Future<List<WorkoutEntry>> getEntries(int exerciseId) async {
    final raw = await _prefs.getString('$_entriesPrefix$exerciseId');
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List;
      final parsed = <WorkoutEntry>[];
      var changed = false;
      for (final item in list) {
        try {
          parsed.add(
            WorkoutEntry.fromMap(Map<String, dynamic>.from(item as Map)),
          );
        } catch (_) {
          changed = true;
        }
      }
      if (changed) {
        await saveEntries(exerciseId, parsed);
      }
      return parsed;
    } catch (_) {
      await _prefs.remove('$_entriesPrefix$exerciseId');
      return [];
    }
  }

  Future<void> addEntry(WorkoutEntry entry) async {
    final entries = await getEntries(entry.exerciseId);
    entries.add(entry);
    await saveEntries(entry.exerciseId, entries);
  }

  Future<void> removeEntry(int exerciseId, int entryId) async {
    final entries = await getEntries(exerciseId);
    entries.removeWhere((e) => e.id == entryId);
    await saveEntries(exerciseId, entries);
  }

  // --- Training Days ---

  Future<void> saveTrainingDays(Set<DateTime> days) async {
    final list = days.map((d) => d.toIso8601String()).toList();
    await _prefs.setString(_trainingDaysKey, jsonEncode(list));
    await _verifySave(_trainingDaysKey);
  }

  Future<Set<DateTime>> getTrainingDays() async {
    final raw = await _prefs.getString(_trainingDaysKey);
    if (raw == null) return {};
    try {
      final list = jsonDecode(raw) as List;
      final parsed = <DateTime>{};
      var changed = false;
      for (final item in list) {
        try {
          final date = DateTime.parse(item.toString());
          parsed.add(DateTime(date.year, date.month, date.day));
        } catch (_) {
          changed = true;
        }
      }
      if (changed) {
        await saveTrainingDays(parsed);
      }
      return parsed;
    } catch (_) {
      await _prefs.remove(_trainingDaysKey);
      return {};
    }
  }

  // --- Pending Operations (Sync-Queue) ---

  Future<List<Map<String, dynamic>>> getPendingOps() async {
    final raw = await _prefs.getString(_pendingOpsKey);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List;
      final parsed = <Map<String, dynamic>>[];
      var changed = false;
      for (final item in list) {
        try {
          parsed.add(Map<String, dynamic>.from(item as Map));
        } catch (_) {
          changed = true;
        }
      }
      if (changed) {
        await savePendingOps(parsed);
      }
      return parsed;
    } catch (_) {
      await _prefs.remove(_pendingOpsKey);
      return [];
    }
  }

  Future<void> addPendingOp(Map<String, dynamic> op) async {
    final ops = await getPendingOps();
    ops.add(op);
    await _prefs.setString(_pendingOpsKey, jsonEncode(ops));
  }

  Future<void> savePendingOps(List<Map<String, dynamic>> ops) async {
    await _prefs.setString(_pendingOpsKey, jsonEncode(ops));
    await _verifySave(_pendingOpsKey);
  }

  Future<void> clearPendingOps() async {
    await _prefs.remove(_pendingOpsKey);
  }

  // --- Lokale IDs für Offline-erstellte Einträge ---

  Future<int> nextLocalId() async {
    final id = ((await _prefs.getInt(_nextLocalIdKey)) ?? -1) - 1;
    await _prefs.setInt(_nextLocalIdKey, id);
    return id; // Negative IDs = lokal erstellt, noch nicht synced
  }

  /// Alles löschen (bei Logout).
  Future<void> clear() async {
    await _prefs.clear();
  }
}
