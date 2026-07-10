import 'package:intl/intl.dart';
import '../l10n/app_localizations.dart';
import '../models/exercise.dart';
import '../models/workout_entry.dart';
import '../database/database_helper.dart';
import 'share_file.dart';

class ExportService {
  static final _dateFormat = DateFormat('dd.MM.yyyy');
  static final _fileDate = DateFormat('yyyy-MM-dd');

  /// CSV für eine einzelne Übung exportieren.
  static Future<void> exportExercise(
    Exercise exercise,
    List<WorkoutEntry> entries,
    WeightUnit unit,
  ) async {
    final csv = StringBuffer();
    csv.writeln('Datum;Gewicht (${unit.label});Wiederholungen');
    for (final e in entries) {
      csv.writeln(
        '${_dateFormat.format(e.date)};${unit.formatStoredKg(e.weight)};${e.reps}',
      );
    }

    final fileName =
        '${exercise.name.replaceAll(RegExp(r'[^\w]'), '_')}_${_fileDate.format(DateTime.now())}.csv';
    await _shareFile(fileName, csv.toString());
  }

  /// CSV für alle Übungen + Einträge exportieren.
  static Future<void> exportAll(WeightUnit unit) async {
    final db = DatabaseHelper();
    final exercises = await db.getExercises();

    final csv = StringBuffer();
    csv.writeln('Gerät;Datum;Gewicht (${unit.label});Wiederholungen');
    for (final exercise in exercises) {
      final entries = await db.getEntriesForExercise(exercise.id!);
      for (final e in entries) {
        csv.writeln(
          '${_escapeCsv(exercise.name)};${_dateFormat.format(e.date)};${unit.formatStoredKg(e.weight)};${e.reps}',
        );
      }
    }

    final fileName =
        'Trainingshistorie_${_fileDate.format(DateTime.now())}.csv';
    await _shareFile(fileName, csv.toString());
  }

  static String _escapeCsv(String value) {
    if (value.contains(';') || value.contains('"') || value.contains('\n')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }

  static Future<void> _shareFile(String fileName, String content) async {
    await shareFile(fileName, content);
  }
}
