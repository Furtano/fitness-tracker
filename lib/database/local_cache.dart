import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/exercise.dart';
import '../models/workout_entry.dart';

/// Lokaler Cache für Offline-Betrieb. Speichert in SharedPreferences.
class LocalCache {
  static const _exercisesKey = 'cached_exercises';
  static const _entriesPrefix = 'cached_entries_';
  static const _trainingDaysKey = 'cached_training_days';
  static const _pendingOpsKey = 'pending_operations';
  static const _nextLocalIdKey = 'next_local_id';

  // --- Exercises ---

  Future<void> saveExercises(List<Exercise> exercises) async {
    final prefs = await SharedPreferences.getInstance();
    final json = exercises.map((e) => e.toMap()).toList();
    await prefs.setString(_exercisesKey, jsonEncode(json));
  }

  Future<List<Exercise>> getExercises() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_exercisesKey);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List;
    return list
        .map((m) => Exercise.fromMap(Map<String, dynamic>.from(m as Map)))
        .toList();
  }

  Future<void> addExercise(Exercise exercise) async {
    final exercises = await getExercises();
    exercises.add(exercise);
    await saveExercises(exercises);
  }

  Future<void> removeExercise(int id) async {
    final exercises = await getExercises();
    exercises.removeWhere((e) => e.id == id);
    await saveExercises(exercises);
    // Auch zugehörige Einträge löschen
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_entriesPrefix$id');
  }

  // --- Entries ---

  Future<void> saveEntries(int exerciseId, List<WorkoutEntry> entries) async {
    final prefs = await SharedPreferences.getInstance();
    final json = entries.map((e) => e.toMap()).toList();
    await prefs.setString('$_entriesPrefix$exerciseId', jsonEncode(json));
  }

  Future<List<WorkoutEntry>> getEntries(int exerciseId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_entriesPrefix$exerciseId');
    if (raw == null) return [];
    final list = jsonDecode(raw) as List;
    return list
        .map((m) => WorkoutEntry.fromMap(Map<String, dynamic>.from(m as Map)))
        .toList();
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
    final prefs = await SharedPreferences.getInstance();
    final list = days.map((d) => d.toIso8601String()).toList();
    await prefs.setString(_trainingDaysKey, jsonEncode(list));
  }

  Future<Set<DateTime>> getTrainingDays() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_trainingDaysKey);
    if (raw == null) return {};
    final list = jsonDecode(raw) as List;
    return list
        .map((s) => DateTime.parse(s as String))
        .map((d) => DateTime(d.year, d.month, d.day))
        .toSet();
  }

  // --- Pending Operations (Sync-Queue) ---

  Future<List<Map<String, dynamic>>> getPendingOps() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_pendingOpsKey);
    if (raw == null) return [];
    return (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
  }

  Future<void> addPendingOp(Map<String, dynamic> op) async {
    final ops = await getPendingOps();
    ops.add(op);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pendingOpsKey, jsonEncode(ops));
  }

  Future<void> savePendingOps(List<Map<String, dynamic>> ops) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pendingOpsKey, jsonEncode(ops));
  }

  Future<void> clearPendingOps() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_pendingOpsKey);
  }

  // --- Lokale IDs für Offline-erstellte Einträge ---

  Future<int> nextLocalId() async {
    final prefs = await SharedPreferences.getInstance();
    final id = (prefs.getInt(_nextLocalIdKey) ?? -1) - 1;
    await prefs.setInt(_nextLocalIdKey, id);
    return id; // Negative IDs = lokal erstellt, noch nicht synced
  }

  /// Alles löschen (bei Logout).
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}
