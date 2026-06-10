import '../models/workout_entry.dart';

enum PrType {
  weight, // Neues max Gewicht
  volume, // Neues max Volumen (Gewicht × Wdh)
}

class PersonalRecord {
  final PrType type;
  final double oldValue;
  final double newValue;

  PersonalRecord({
    required this.type,
    required this.oldValue,
    required this.newValue,
  });

  String get label {
    switch (type) {
      case PrType.weight:
        return 'Neuer Gewichtsrekord!';
      case PrType.volume:
        return 'Neues Volumen-PR!';
    }
  }

  String get detail {
    switch (type) {
      case PrType.weight:
        return '${newValue.toStringAsFixed(1)} kg (vorher: ${oldValue.toStringAsFixed(1)} kg)';
      case PrType.volume:
        return '${newValue.toStringAsFixed(0)} kg·Wdh (vorher: ${oldValue.toStringAsFixed(0)} kg·Wdh)';
    }
  }
}

class PrService {
  /// Prüft ob ein neuer Eintrag einen persönlichen Rekord darstellt.
  /// Gibt Liste der gebrochenen Rekorde zurück (kann leer sein).
  static List<PersonalRecord> checkForPr(
      WorkoutEntry newEntry, List<WorkoutEntry> existingEntries) {
    if (existingEntries.isEmpty) return [];

    final records = <PersonalRecord>[];

    // Max Gewicht prüfen
    final oldMaxWeight = existingEntries
        .map((e) => e.weight)
        .reduce((a, b) => a > b ? a : b);
    if (newEntry.weight > oldMaxWeight) {
      records.add(PersonalRecord(
        type: PrType.weight,
        oldValue: oldMaxWeight,
        newValue: newEntry.weight,
      ));
    }

    // Max Volumen prüfen (Gewicht × Wiederholungen)
    final newVolume = newEntry.weight * newEntry.reps;
    final oldMaxVolume = existingEntries
        .map((e) => e.weight * e.reps)
        .reduce((a, b) => a > b ? a : b);
    if (newVolume > oldMaxVolume) {
      records.add(PersonalRecord(
        type: PrType.volume,
        oldValue: oldMaxVolume,
        newValue: newVolume,
      ));
    }

    return records;
  }

  /// Prüft ob Eintrag ein Gewichts-PR ist (für Badge in Liste).
  static bool isWeightPr(WorkoutEntry entry, List<WorkoutEntry> allEntries) {
    final entriesUpToDate = allEntries
        .where((e) =>
            e.date.isBefore(entry.date) ||
            (e.date == entry.date && e.id != entry.id && (e.id ?? 0) < (entry.id ?? 0)))
        .toList();
    if (entriesUpToDate.isEmpty) return false;
    final prevMax = entriesUpToDate
        .map((e) => e.weight)
        .reduce((a, b) => a > b ? a : b);
    return entry.weight > prevMax;
  }
}
