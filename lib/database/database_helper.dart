import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/exercise.dart';
import '../models/training_plan.dart';
import '../models/workout_entry.dart';
import 'local_cache.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static const _configuredBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const _serverStorageEnabledByDefault = false;
  static const _requestTimeout = Duration(seconds: 10);
  static const _defaultExercisesSeedVersion = 1;

  bool _serverStorageEnabled = _serverStorageEnabledByDefault;
  String? _token;
  final loggedIn = ValueNotifier<bool>(!_serverStorageEnabledByDefault);
  final isOnline = ValueNotifier<bool>(true);
  final pendingCount = ValueNotifier<int>(0);

  static final List<Exercise> _defaultExercises = [
    Exercise(name: 'Latzug', defaultNameKey: 'latPulldown'),
    Exercise(name: 'Brustpresse', defaultNameKey: 'chestPress'),
    Exercise(name: 'Beinpresse', defaultNameKey: 'legPress'),
    Exercise(name: 'Beinstrecker', defaultNameKey: 'legExtension'),
    Exercise(name: 'Beinbeuger', defaultNameKey: 'legCurl'),
    Exercise(name: 'Schulterpresse', defaultNameKey: 'shoulderPress'),
    Exercise(name: 'Rudermaschine', defaultNameKey: 'rowingMachine'),
    Exercise(name: 'Butterfly', defaultNameKey: 'pecDeck'),
    Exercise(name: 'Reverse Butterfly', defaultNameKey: 'reversePecDeck'),
    Exercise(name: 'Kabelzug', defaultNameKey: 'cableMachine'),
    Exercise(name: 'Bauchmaschine', defaultNameKey: 'abMachine'),
    Exercise(name: 'Rückenstrecker', defaultNameKey: 'backExtension'),
    Exercise(name: 'Adduktorenmaschine', defaultNameKey: 'adductorMachine'),
    Exercise(name: 'Abduktorenmaschine', defaultNameKey: 'abductorMachine'),
    Exercise(name: 'Laufband', defaultNameKey: 'treadmill'),
    Exercise(name: 'Ergometer', defaultNameKey: 'ergometer'),
  ];

  final _cache = LocalCache();

  String get _baseUrl {
    if (_configuredBaseUrl.isNotEmpty) return _configuredBaseUrl;
    if (kIsWeb) return 'http://localhost:3000';

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'http://10.0.2.2:3000';
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        return 'http://localhost:3000';
      case TargetPlatform.fuchsia:
        return 'http://localhost:3000';
    }
  }

  Map<String, String> get _h => {
    'Content-Type': 'application/json',
    if (_token != null) 'Authorization': 'Bearer $_token',
  };

  Future<http.Response> _post(String path, {Map<String, dynamic>? body}) {
    return http
        .post(
          Uri.parse('$_baseUrl$path'),
          headers: _h,
          body: body == null ? null : jsonEncode(body),
        )
        .timeout(_requestTimeout);
  }

  Future<http.Response> _get(String path) {
    return http
        .get(Uri.parse('$_baseUrl$path'), headers: _h)
        .timeout(_requestTimeout);
  }

  Future<http.Response> _delete(String path) {
    return http
        .delete(Uri.parse('$_baseUrl$path'), headers: _h)
        .timeout(_requestTimeout);
  }

  String _connectionErrorMessage(Object error) {
    if (error is TimeoutException) {
      return 'Server antwortet nicht. API-Adresse pruefen und Server starten.';
    }
    return 'Keine Verbindung zum Server';
  }

  bool get serverStorageEnabled => _serverStorageEnabled;

  Future<void> setServerStorageEnabled(bool enabled) async {
    _serverStorageEnabled = false;
    _token = null;
    loggedIn.value = true;
    isOnline.value = true;
    await _cache.clearPendingOps();
    pendingCount.value = 0;
  }

  // --- Auth ---

  Future<String?> register(String email, String password) async {
    if (!_serverStorageEnabled) {
      return 'Server-Speicherung ist deaktiviert.';
    }

    try {
      final res = await _post(
        '/api/register',
        body: {'email': email, 'password': password},
      );
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200) {
        _token = data['token'] as String;
        loggedIn.value = true;
        isOnline.value = true;
        return null;
      }
      return data['error'] as String? ?? 'Unbekannter Fehler';
    } catch (error) {
      return _connectionErrorMessage(error);
    }
  }

  Future<String?> login(String email, String password) async {
    if (!_serverStorageEnabled) {
      return 'Server-Speicherung ist deaktiviert.';
    }

    try {
      final res = await _post(
        '/api/login',
        body: {'email': email, 'password': password},
      );
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200) {
        _token = data['token'] as String;
        loggedIn.value = true;
        isOnline.value = true;
        // Nach Login: Server-Daten in Cache laden
        _syncFromServer();
        return null;
      }
      return data['error'] as String? ?? 'Unbekannter Fehler';
    } catch (error) {
      return _connectionErrorMessage(error);
    }
  }

  void logout() {
    if (!_serverStorageEnabled) return;

    _token = null;
    loggedIn.value = false;
    _cache.clear();
  }

  // --- Server-Sync im Hintergrund ---

  Future<void> _syncFromServer() async {
    if (!_serverStorageEnabled) return;

    try {
      // Exercises vom Server holen und cachen
      final res = await _get('/api/exercises');
      final list = jsonDecode(res.body) as List;
      final exercises =
          list
              .map((m) => Exercise.fromMap(Map<String, dynamic>.from(m as Map)))
              .toList();
      final localExercises = await _cache.getExercises();
      final mergedExercises = _mergeExercises(
        local: localExercises,
        remote: exercises,
      );
      await _cache.saveExercises(mergedExercises);

      // Entries für jede Übung cachen
      for (final exercise in mergedExercises) {
        final id = exercise.id;
        if (id == null) continue;

        // Lokale (negative) Übungen sind noch nicht auf dem Server bekannt.
        if (id < 0) {
          continue;
        }

        final entryRes = await _get('/api/exercises/$id/entries');
        final entryList = jsonDecode(entryRes.body) as List;
        final remoteEntries =
            entryList
                .map(
                  (m) =>
                      WorkoutEntry.fromMap(Map<String, dynamic>.from(m as Map)),
                )
                .toList();
        final localEntries = await _cache.getEntries(id);
        final mergedEntries = _mergeEntries(
          local: localEntries,
          remote: remoteEntries,
        );
        await _cache.saveEntries(id, mergedEntries);
      }

      // Training days cachen
      final daysRes = await _get('/api/training-days');
      final daysList = jsonDecode(daysRes.body) as List;
      final days =
          daysList
              .map((s) => DateTime.parse(s as String))
              .map((d) => DateTime(d.year, d.month, d.day))
              .toSet();
      await _cache.saveTrainingDays(days);

      isOnline.value = true;
    } catch (_) {
      // Sync fehlgeschlagen — kein Problem, Cache bleibt bestehen
    }
  }

  /// Pending Ops an Server senden. Wird nach erfolgreichen Requests aufgerufen.
  Future<void> syncPending() async {
    if (!_serverStorageEnabled) return;

    final ops = await _cache.getPendingOps();
    if (ops.isEmpty) return;

    final remaining = <Map<String, dynamic>>[];
    for (final op in ops) {
      try {
        switch (op['type']) {
          case 'insertExercise':
            await _post(
              '/api/exercises',
              body: {'name': op['name'], 'iconCode': op['iconCode']},
            );
          case 'deleteExercise':
            await _delete('/api/exercises/${op['id']}');
          case 'insertEntry':
            await _post(
              '/api/entries',
              body: {
                'exerciseId': op['exerciseId'],
                'weight': op['weight'],
                'reps': op['reps'],
                'date': op['date'],
              },
            );
          case 'deleteEntry':
            await _delete('/api/entries/${op['id']}');
        }
      } catch (_) {
        remaining.add(op);
      }
    }

    await _cache.savePendingOps(remaining);
    pendingCount.value = remaining.length;

    // Nach Sync: frische Daten vom Server holen
    if (remaining.length < ops.length) {
      await _syncFromServer();
    }
  }

  // --- Exercises ---

  Future<int> insertExercise(Exercise exercise) async {
    if (!_serverStorageEnabled) {
      final id = exercise.id ?? await _cache.nextLocalId();
      await _cache.addExercise(
        Exercise(
          id: id,
          name: exercise.name,
          iconCode: exercise.iconCode,
          defaultNameKey: exercise.defaultNameKey,
        ),
      );
      isOnline.value = true;
      return id;
    }

    try {
      final res = await _post(
        '/api/exercises',
        body: {'name': exercise.name, 'iconCode': exercise.iconCode},
      );
      final id = (jsonDecode(res.body) as Map)['id'] as int;
      // Cache aktualisieren
      await _cache.addExercise(
        Exercise(
          id: id,
          name: exercise.name,
          iconCode: exercise.iconCode,
          defaultNameKey: exercise.defaultNameKey,
        ),
      );
      isOnline.value = true;
      await syncPending();
      return id;
    } catch (_) {
      // Offline: lokal speichern + queue
      isOnline.value = false;
      final localId = await _cache.nextLocalId();
      final localExercise = Exercise(
        id: localId,
        name: exercise.name,
        iconCode: exercise.iconCode,
        defaultNameKey: exercise.defaultNameKey,
      );
      await _cache.addExercise(localExercise);
      await _cache.addPendingOp({
        'type': 'insertExercise',
        'name': exercise.name,
        'iconCode': exercise.iconCode,
      });
      pendingCount.value = (await _cache.getPendingOps()).length;
      return localId;
    }
  }

  Future<List<Exercise>> getExercises() async {
    if (!_serverStorageEnabled) {
      await _seedDefaultExercisesIfNeeded();
      isOnline.value = true;
      return _cache.getExercises();
    }

    try {
      final res = await _get('/api/exercises');
      final list = jsonDecode(res.body) as List;
      final remoteExercises =
          list
              .map((m) => Exercise.fromMap(Map<String, dynamic>.from(m as Map)))
              .toList();
      final localExercises = await _cache.getExercises();
      final exercises = _mergeExercises(
        local: localExercises,
        remote: remoteExercises,
      );
      await _cache.saveExercises(exercises);
      isOnline.value = true;
      // Im Hintergrund pending ops abarbeiten
      syncPending();
      return exercises;
    } catch (_) {
      isOnline.value = false;
      return _cache.getExercises();
    }
  }

  Future<void> _seedDefaultExercisesIfNeeded() async {
    final seedVersion = await _cache.getDefaultExercisesSeedVersion();
    if (seedVersion >= _defaultExercisesSeedVersion) return;

    final existing = await _cache.getExercises();
    final existingNames = existing.map((exercise) => exercise.name).toSet();
    for (final exercise in _defaultExercises) {
      if (existingNames.contains(exercise.name)) continue;

      final id = await _cache.nextLocalId();
      await _cache.addExercise(
        Exercise(
          id: id,
          name: exercise.name,
          iconCode: exercise.iconCode,
          defaultNameKey: exercise.defaultNameKey,
        ),
      );
    }
    await _cache.markDefaultExercisesSeedVersion(_defaultExercisesSeedVersion);
  }

  Future<void> deleteExercise(int id) async {
    if (!_serverStorageEnabled) {
      await _cache.removeExercise(id);
      await _refreshLocalTrainingDays();
      isOnline.value = true;
      return;
    }

    // Sofort aus Cache löschen
    await _cache.removeExercise(id);
    try {
      await _delete('/api/exercises/$id');
      isOnline.value = true;
    } catch (_) {
      if (id > 0) {
        // Nur server-bekannte IDs queuen
        isOnline.value = false;
        await _cache.addPendingOp({'type': 'deleteExercise', 'id': id});
        pendingCount.value = (await _cache.getPendingOps()).length;
      }
    }
  }

  // --- Training Plans ---

  Future<int> insertTrainingPlan(TrainingPlan plan) async {
    final id = plan.id ?? await _cache.nextLocalId();
    await _cache.addTrainingPlan(plan.copyWith(id: id));
    isOnline.value = true;
    return id;
  }

  Future<List<TrainingPlan>> getTrainingPlans() async {
    isOnline.value = true;
    return _cache.getTrainingPlans();
  }

  Future<void> updateTrainingPlan(TrainingPlan plan) async {
    await _cache.updateTrainingPlan(plan);
    isOnline.value = true;
  }

  Future<void> deleteTrainingPlan(int id) async {
    await _cache.removeTrainingPlan(id);
    isOnline.value = true;
  }

  // --- Workout Entries ---

  Future<int> insertWorkoutEntry(WorkoutEntry entry) async {
    if (!_serverStorageEnabled) {
      final id = entry.id ?? await _cache.nextLocalId();
      await _cache.addEntry(
        WorkoutEntry(
          id: id,
          exerciseId: entry.exerciseId,
          weight: entry.weight,
          reps: entry.reps,
          date: entry.date,
        ),
      );
      await _refreshLocalTrainingDays();
      isOnline.value = true;
      return id;
    }

    try {
      final res = await _post(
        '/api/entries',
        body: {
          'exerciseId': entry.exerciseId,
          'weight': entry.weight,
          'reps': entry.reps,
          'date': entry.date.toIso8601String(),
        },
      );
      final id = (jsonDecode(res.body) as Map)['id'] as int;
      await _cache.addEntry(
        WorkoutEntry(
          id: id,
          exerciseId: entry.exerciseId,
          weight: entry.weight,
          reps: entry.reps,
          date: entry.date,
        ),
      );
      isOnline.value = true;
      await syncPending();
      return id;
    } catch (_) {
      isOnline.value = false;
      final localId = await _cache.nextLocalId();
      await _cache.addEntry(
        WorkoutEntry(
          id: localId,
          exerciseId: entry.exerciseId,
          weight: entry.weight,
          reps: entry.reps,
          date: entry.date,
        ),
      );
      await _cache.addPendingOp({
        'type': 'insertEntry',
        'exerciseId': entry.exerciseId,
        'weight': entry.weight,
        'reps': entry.reps,
        'date': entry.date.toIso8601String(),
      });
      pendingCount.value = (await _cache.getPendingOps()).length;
      return localId;
    }
  }

  Future<List<WorkoutEntry>> getEntriesForExercise(int exerciseId) async {
    if (!_serverStorageEnabled) {
      isOnline.value = true;
      return _cache.getEntries(exerciseId);
    }

    try {
      final res = await _get('/api/exercises/$exerciseId/entries');
      final list = jsonDecode(res.body) as List;
      final remoteEntries =
          list
              .map(
                (m) =>
                    WorkoutEntry.fromMap(Map<String, dynamic>.from(m as Map)),
              )
              .toList();
      final localEntries = await _cache.getEntries(exerciseId);
      final entries = _mergeEntries(local: localEntries, remote: remoteEntries);
      await _cache.saveEntries(exerciseId, entries);
      isOnline.value = true;
      return entries;
    } catch (_) {
      isOnline.value = false;
      return _cache.getEntries(exerciseId);
    }
  }

  Future<void> deleteWorkoutEntry(int id, {int? exerciseId}) async {
    if (!_serverStorageEnabled) {
      if (exerciseId != null) {
        await _cache.removeEntry(exerciseId, id);
      } else {
        await _removeEntryFromAnyExercise(id);
      }
      await _refreshLocalTrainingDays();
      isOnline.value = true;
      return;
    }

    // Aus Cache löschen
    if (exerciseId != null) {
      await _cache.removeEntry(exerciseId, id);
    }
    try {
      await _delete('/api/entries/$id');
      isOnline.value = true;
    } catch (_) {
      if (id > 0) {
        isOnline.value = false;
        await _cache.addPendingOp({'type': 'deleteEntry', 'id': id});
        pendingCount.value = (await _cache.getPendingOps()).length;
      }
    }
  }

  Future<Set<DateTime>> getTrainingDays() async {
    if (!_serverStorageEnabled) {
      await _refreshLocalTrainingDays();
      isOnline.value = true;
      return _cache.getTrainingDays();
    }

    try {
      final res = await _get('/api/training-days');
      final list = jsonDecode(res.body) as List;
      final days = <DateTime>{};
      for (final dateStr in list) {
        final date = DateTime.parse(dateStr as String);
        days.add(DateTime(date.year, date.month, date.day));
      }
      await _cache.saveTrainingDays(days);
      isOnline.value = true;
      return days;
    } catch (_) {
      isOnline.value = false;
      return _cache.getTrainingDays();
    }
  }

  Future<void> _refreshLocalTrainingDays() async {
    final exercises = await _cache.getExercises();
    final days = <DateTime>{};

    for (final exercise in exercises) {
      final id = exercise.id;
      if (id == null) continue;

      final entries = await _cache.getEntries(id);
      for (final entry in entries) {
        final date = entry.date;
        days.add(DateTime(date.year, date.month, date.day));
      }
    }

    await _cache.saveTrainingDays(days);
  }

  Future<void> _removeEntryFromAnyExercise(int entryId) async {
    final exercises = await _cache.getExercises();
    for (final exercise in exercises) {
      final id = exercise.id;
      if (id == null) continue;

      final entries = await _cache.getEntries(id);
      final hasEntry = entries.any((entry) => entry.id == entryId);
      if (hasEntry) {
        await _cache.removeEntry(id, entryId);
        return;
      }
    }
  }

  List<Exercise> _mergeExercises({
    required List<Exercise> local,
    required List<Exercise> remote,
  }) {
    final byId = <int, Exercise>{};
    for (final exercise in remote) {
      final id = exercise.id;
      if (id != null) byId[id] = exercise;
    }

    final merged = [...remote];
    for (final exercise in local) {
      final id = exercise.id;
      if (id == null) {
        merged.add(exercise);
        continue;
      }

      if (!byId.containsKey(id)) {
        merged.add(exercise);
      }
    }

    return merged;
  }

  List<WorkoutEntry> _mergeEntries({
    required List<WorkoutEntry> local,
    required List<WorkoutEntry> remote,
  }) {
    final byId = <int, WorkoutEntry>{};
    for (final entry in remote) {
      final id = entry.id;
      if (id != null) byId[id] = entry;
    }

    final merged = [...remote];
    for (final entry in local) {
      final id = entry.id;
      if (id == null) {
        merged.add(entry);
        continue;
      }

      if (!byId.containsKey(id)) {
        merged.add(entry);
      }
    }

    return merged;
  }
}
