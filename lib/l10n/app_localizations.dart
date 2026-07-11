import 'package:flutter/material.dart';

enum AppTheme {
  teal(Colors.teal),
  forest(Color(0xFF3F7D20)),
  ocean(Color(0xFF0B75B7)),
  ember(Color(0xFFC65A1E)),
  berry(Color(0xFFB12A5B));

  const AppTheme(this.seedColor);

  final Color seedColor;
}

enum WeightUnit {
  kg,
  lb;

  static const _poundsPerKilogram = 2.2046226218;

  String get label => switch (this) {
    WeightUnit.kg => 'kg',
    WeightUnit.lb => 'lb',
  };

  double fromStoredKg(double weightKg) => switch (this) {
    WeightUnit.kg => weightKg,
    WeightUnit.lb => weightKg * _poundsPerKilogram,
  };

  double toStoredKg(double displayWeight) => switch (this) {
    WeightUnit.kg => displayWeight,
    WeightUnit.lb => displayWeight / _poundsPerKilogram,
  };

  String formatStoredKg(double weightKg) =>
      fromStoredKg(weightKg).toStringAsFixed(1);
}

class AppLocalizations {
  AppLocalizations(this.locale);

  final Locale locale;

  static const supportedLocales = [Locale('de'), Locale('en'), Locale('es')];

  static const delegate = _AppLocalizationsDelegate();

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static String languageName(Locale locale) {
    switch (locale.languageCode) {
      case 'en':
        return 'English';
      case 'es':
        return 'Español';
      case 'de':
      default:
        return 'Deutsch';
    }
  }

  String get _languageCode {
    if (['de', 'en', 'es'].contains(locale.languageCode)) {
      return locale.languageCode;
    }
    return 'de';
  }

  String get dateLocale {
    switch (_languageCode) {
      case 'en':
        return 'en_US';
      case 'es':
        return 'es_ES';
      case 'de':
      default:
        return 'de_DE';
    }
  }

  String get appTitle => 'Fitness Tracker';
  String get language => _text('language');
  String get theme => _text('theme');
  String get themeMode => _text('themeMode');
  String get exercises => _text('exercises');
  String get trainingPlans => _text('trainingPlans');
  String get calendar => _text('calendar');
  String get server => _text('server');
  String get local => _text('local');
  String get newExercise => _text('newExercise');
  String get exerciseHint => _text('exerciseHint');
  String get cancel => _text('cancel');
  String get save => _text('save');
  String get deleteQuestion => _text('deleteQuestion');
  String get delete => _text('delete');
  String get undo => _text('undo');
  String get exportAll => _text('exportAll');
  String get logout => _text('logout');
  String get syncNow => _text('syncNow');
  String get refresh => _text('refresh');
  String get emptyExercises => _text('emptyExercises');
  String get emptyTrainingPlans => _text('emptyTrainingPlans');
  String get newTrainingPlan => _text('newTrainingPlan');
  String get trainingPlanHint => _text('trainingPlanHint');
  String get createExercisesFirst => _text('createExercisesFirst');
  String get currentTrainingStop => _text('currentTrainingStop');
  String get finishTrainingPlan => _text('finishTrainingPlan');
  String get archiveTrainingPlan => _text('archiveTrainingPlan');
  String get shareTrainingPlan => _text('shareTrainingPlan');
  String get shareOnInstagram => _text('shareOnInstagram');
  String get trainingPlanCompletedTitle => _text('trainingPlanCompletedTitle');
  String get trainingPlanCompletedMessage =>
      _text('trainingPlanCompletedMessage');
  String get trainingPlanShareHeadline => _text('trainingPlanShareHeadline');
  String get trainingPlanShareSubtitle => _text('trainingPlanShareSubtitle');
  String get done => _text('done');
  String trainingPlanRuns(int count) =>
      _template('trainingPlanRuns', {'count': '$count'});
  String trainingPlanRun(String date) =>
      _template('trainingPlanRun', {'date': date});
  String get resetTrainingPlan => _text('resetTrainingPlan');
  String get deletedExercise => _text('deletedExercise');
  String get addTraining => _text('addTraining');
  String get weightKg => _text('weightKg');
  String get weightUnit => _text('weightUnit');
  String get reps => _text('reps');
  String get date => _text('date');
  String get invalidEntry => _text('invalidEntry');
  String get personalRecord => _text('personalRecord');
  String get keepGoing => _text('keepGoing');
  String get exportCsv => _text('exportCsv');
  String get emptyEntries => _text('emptyEntries');
  String get trainingCalendar => _text('trainingCalendar');
  String get emailInvalid => _text('emailInvalid');
  String get passwordTooShort => _text('passwordTooShort');
  String get serverConnectionFailed => _text('serverConnectionFailed');
  String get email => 'E-Mail';
  String get password => _text('password');
  String get showPassword => _text('showPassword');
  String get hidePassword => _text('hidePassword');
  String get login => _text('login');
  String get register => _text('register');
  String get registerPrompt => _text('registerPrompt');
  String get loginPrompt => _text('loginPrompt');
  String get newWeightRecord => _text('newWeightRecord');
  String get newVolumeRecord => _text('newVolumeRecord');
  String get previous => _text('previous');

  String trainingPlanProgress(int completed, int total) => _template(
    'trainingPlanProgress',
    {'completed': '$completed', 'total': '$total'},
  );

  String trainingStop(int index) =>
      _template('trainingStop', {'index': '$index'});

  String themeName(AppTheme theme) {
    return switch (theme) {
      AppTheme.teal => _text('themeTeal'),
      AppTheme.forest => _text('themeForest'),
      AppTheme.ocean => _text('themeOcean'),
      AppTheme.ember => _text('themeEmber'),
      AppTheme.berry => _text('themeBerry'),
    };
  }

  String themeModeName(ThemeMode themeMode) {
    return switch (themeMode) {
      ThemeMode.system => _text('themeModeSystem'),
      ThemeMode.light => _text('themeModeLight'),
      ThemeMode.dark => _text('themeModeDark'),
    };
  }

  String trainingPlanShareSummary(
    int exercises,
    int reps,
    String volume,
    String unit,
  ) => _template('trainingPlanShareSummary', {
    'exercises': '$exercises',
    'reps': '$reps',
    'volume': volume,
    'unit': unit,
  });

  String trainingPlanShareCaption(
    String plan,
    int exercises,
    int reps,
    String volume,
    String unit,
  ) => _template('trainingPlanShareCaption', {
    'plan': plan,
    'exercises': '$exercises',
    'reps': '$reps',
    'volume': volume,
    'unit': unit,
  });

  String exerciseName(String name, {String? defaultNameKey}) {
    final key = defaultNameKey ?? _defaultExerciseKeyByGermanName[name];
    if (key == null) return name;
    return _defaultExerciseNames[_languageCode]?[key] ?? name;
  }

  List<String> get weekdays {
    switch (_languageCode) {
      case 'en':
        return ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      case 'es':
        return ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
      case 'de':
      default:
        return ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'];
    }
  }

  String deleteExerciseMessage(String name) =>
      _template('deleteExerciseMessage', {'name': name});

  String exerciseDeleted(String name) =>
      _template('exerciseDeleted', {'name': name});

  String pendingSync(int count) =>
      _template('pendingSync', {'count': '$count'});

  String get offlineMode => _text('offlineMode');

  WeightUnit get defaultWeightUnit {
    return _languageCode == 'en' ? WeightUnit.lb : WeightUnit.kg;
  }

  String weightLabel(WeightUnit unit) =>
      _template('weightLabel', {'unit': unit.label});

  String entryDeleted(double weight, int reps, WeightUnit unit) =>
      _template('entryDeleted', {
        'weight': unit.formatStoredKg(weight),
        'unit': unit.label,
        'reps': '$reps',
      });

  String entryTitle(double weight, int reps, WeightUnit unit) =>
      _template('entryTitle', {
        'weight': unit.formatStoredKg(weight),
        'unit': unit.label,
        'reps': '$reps',
      });

  String recordDetail(
    double newValue,
    double oldValue, {
    required bool volume,
    required WeightUnit unit,
  }) {
    final unitLabel = volume ? _volumeUnit(unit) : unit.label;
    final newText =
        volume
            ? unit.fromStoredKg(newValue).toStringAsFixed(0)
            : unit.formatStoredKg(newValue);
    final oldText =
        volume
            ? unit.fromStoredKg(oldValue).toStringAsFixed(0)
            : unit.formatStoredKg(oldValue);
    return _template('recordDetail', {
      'new': newText,
      'old': oldText,
      'unit': unitLabel,
    });
  }

  String _volumeUnit(WeightUnit unit) {
    return _template('volumeUnit', {'unit': unit.label});
  }

  String trainingDaysThisMonth(int count) {
    switch (_languageCode) {
      case 'en':
        return '$count ${count == 1 ? 'training day' : 'training days'} this month';
      case 'es':
        return '$count ${count == 1 ? 'día de entrenamiento' : 'días de entrenamiento'} este mes';
      case 'de':
      default:
        return '$count ${count == 1 ? 'Trainingstag' : 'Trainingstage'} diesen Monat';
    }
  }

  String _template(String key, Map<String, String> values) {
    var text = _text(key);
    for (final entry in values.entries) {
      text = text.replaceAll('{${entry.key}}', entry.value);
    }
    return text;
  }

  String _text(String key) => _localizedValues[_languageCode]![key]!;

  static const Map<String, Map<String, String>> _localizedValues = {
    'de': {
      'language': 'Sprache',
      'theme': 'Theme',
      'themeMode': 'Darstellung',
      'themeTeal': 'Teal',
      'themeForest': 'Wald',
      'themeOcean': 'Ozean',
      'themeEmber': 'Ember',
      'themeBerry': 'Berry',
      'themeModeSystem': 'System',
      'themeModeLight': 'Hell',
      'themeModeDark': 'Dunkel',
      'exercises': 'Geräte',
      'trainingPlans': 'Pläne',
      'calendar': 'Kalender',
      'server': 'Server',
      'local': 'Lokal',
      'newExercise': 'Neues Gerät',
      'exerciseHint': 'z.B. Beinpresse, Latzug...',
      'cancel': 'Abbrechen',
      'save': 'Speichern',
      'deleteQuestion': 'Löschen?',
      'deleteExerciseMessage': '"{name}" und alle Einträge löschen?',
      'delete': 'Löschen',
      'exerciseDeleted': '"{name}" gelöscht',
      'undo': 'Rückgängig',
      'exportAll': 'Alles exportieren',
      'logout': 'Abmelden',
      'pendingSync': '{count} Änderungen warten auf Sync.',
      'offlineMode': 'Offline-Modus: Änderungen werden lokal gespeichert.',
      'syncNow': 'Jetzt sync',
      'refresh': 'Aktualisieren',
      'emptyExercises': 'Noch keine Geräte.\nTippe auf + um eins hinzuzufügen.',
      'emptyTrainingPlans':
          'Noch keine Trainingspläne.\nTippe auf + um Geräte zu einer Route zusammenzustellen.',
      'newTrainingPlan': 'Neuer Plan',
      'trainingPlanHint': 'z.B. Oberkörper, Push Day...',
      'createExercisesFirst':
          'Lege zuerst Geräte an, bevor du einen Plan erstellst.',
      'trainingPlanProgress': '{completed} von {total} Geräten erledigt',
      'trainingStop': 'Stopp {index}',
      'currentTrainingStop': 'Aktueller Stopp',
      'finishTrainingPlan': 'Plan speichern',
      'archiveTrainingPlan': 'Plan archivieren',
      'shareTrainingPlan': 'Training teilen',
      'shareOnInstagram': 'Auf Instagram teilen',
      'trainingPlanCompletedTitle': 'Training geschafft',
      'trainingPlanCompletedMessage':
          'Teile dein Ergebnis als Bild. Wähle im Teilen-Menü Instagram aus, um es zu posten.',
      'trainingPlanShareHeadline': 'TRAINING GESCHAFFT',
      'trainingPlanShareSubtitle': 'Starker Durchlauf, sauber dokumentiert.',
      'trainingPlanShareSummary':
          '{exercises} Geräte · {reps} Wdh · {volume} {unit} Volumen',
      'trainingPlanShareCaption':
          'Training geschafft: {plan}\n{exercises} Geräte, {reps} Wiederholungen, {volume} {unit} Volumen. #fitness #training',
      'done': 'Fertig',
      'trainingPlanRuns': '{count} Durchläufe',
      'trainingPlanRun': 'Durchlauf vom {date}',
      'resetTrainingPlan': 'Plan zurücksetzen',
      'deletedExercise': 'Gelöschtes Gerät',
      'addTraining': 'Training eintragen',
      'weightKg': 'Gewicht (kg)',
      'weightUnit': 'Gewichtseinheit',
      'weightLabel': 'Gewicht ({unit})',
      'reps': 'Wiederholungen',
      'date': 'Datum',
      'invalidEntry':
          'Bitte gültige Werte eingeben (Gewicht > 0, Wiederholungen > 0).',
      'personalRecord': 'Persönlicher Rekord!',
      'keepGoing': 'Weiter so!',
      'exportCsv': 'CSV exportieren',
      'emptyEntries':
          'Noch keine Einträge.\nTippe auf + um Gewicht einzutragen.',
      'entryDeleted': '{weight} {unit} x {reps} Wdh gelöscht',
      'entryTitle': '{weight} {unit} × {reps} Wdh',
      'trainingCalendar': 'Trainingskalender',
      'password': 'Passwort',
      'showPassword': 'Passwort anzeigen',
      'hidePassword': 'Passwort verbergen',
      'login': 'Anmelden',
      'register': 'Registrieren',
      'registerPrompt': 'Noch kein Konto? Registrieren',
      'loginPrompt': 'Schon ein Konto? Anmelden',
      'emailInvalid': 'Bitte eine gültige E-Mail-Adresse eingeben.',
      'passwordTooShort': 'Passwort muss mindestens 6 Zeichen haben.',
      'serverConnectionFailed': 'Verbindung zum Server fehlgeschlagen.',
      'newWeightRecord': 'Neuer Gewichtsrekord!',
      'newVolumeRecord': 'Neues Volumen-PR!',
      'previous': 'vorher',
      'recordDetail': '{new} {unit} (vorher: {old} {unit})',
      'volumeUnit': '{unit}·Wdh',
    },
    'en': {
      'language': 'Language',
      'theme': 'Theme',
      'themeMode': 'Appearance',
      'themeTeal': 'Teal',
      'themeForest': 'Forest',
      'themeOcean': 'Ocean',
      'themeEmber': 'Ember',
      'themeBerry': 'Berry',
      'themeModeSystem': 'System',
      'themeModeLight': 'Light',
      'themeModeDark': 'Dark',
      'exercises': 'Machines',
      'trainingPlans': 'Plans',
      'calendar': 'Calendar',
      'server': 'Server',
      'local': 'Local',
      'newExercise': 'New machine',
      'exerciseHint': 'e.g. leg press, lat pulldown...',
      'cancel': 'Cancel',
      'save': 'Save',
      'deleteQuestion': 'Delete?',
      'deleteExerciseMessage': 'Delete "{name}" and all entries?',
      'delete': 'Delete',
      'exerciseDeleted': '"{name}" deleted',
      'undo': 'Undo',
      'exportAll': 'Export all',
      'logout': 'Log out',
      'pendingSync': '{count} changes waiting to sync.',
      'offlineMode': 'Offline mode: changes are saved locally.',
      'syncNow': 'Sync now',
      'refresh': 'Refresh',
      'emptyExercises': 'No machines yet.\nTap + to add one.',
      'emptyTrainingPlans':
          'No training plans yet.\nTap + to combine machines into a route.',
      'newTrainingPlan': 'New plan',
      'trainingPlanHint': 'e.g. upper body, push day...',
      'createExercisesFirst': 'Create machines before building a plan.',
      'trainingPlanProgress': '{completed} of {total} machines done',
      'trainingStop': 'Stop {index}',
      'currentTrainingStop': 'Current stop',
      'finishTrainingPlan': 'Save plan',
      'archiveTrainingPlan': 'Archive plan',
      'shareTrainingPlan': 'Share training',
      'shareOnInstagram': 'Share on Instagram',
      'trainingPlanCompletedTitle': 'Training complete',
      'trainingPlanCompletedMessage':
          'Share your result as an image. Choose Instagram in the share sheet to post it.',
      'trainingPlanShareHeadline': 'TRAINING COMPLETE',
      'trainingPlanShareSubtitle': 'Strong run, cleanly logged.',
      'trainingPlanShareSummary':
          '{exercises} machines · {reps} reps · {volume} {unit} volume',
      'trainingPlanShareCaption':
          'Training complete: {plan}\n{exercises} machines, {reps} reps, {volume} {unit} volume. #fitness #training',
      'done': 'Done',
      'trainingPlanRuns': '{count} runs',
      'trainingPlanRun': 'Run from {date}',
      'resetTrainingPlan': 'Reset plan',
      'deletedExercise': 'Deleted machine',
      'addTraining': 'Add training',
      'weightKg': 'Weight (kg)',
      'weightUnit': 'Weight unit',
      'weightLabel': 'Weight ({unit})',
      'reps': 'Reps',
      'date': 'Date',
      'invalidEntry': 'Enter valid values (weight > 0, reps > 0).',
      'personalRecord': 'Personal record!',
      'keepGoing': 'Keep going!',
      'exportCsv': 'Export CSV',
      'emptyEntries': 'No entries yet.\nTap + to add a weight.',
      'entryDeleted': '{weight} {unit} x {reps} reps deleted',
      'entryTitle': '{weight} {unit} × {reps} reps',
      'trainingCalendar': 'Training calendar',
      'password': 'Password',
      'showPassword': 'Show password',
      'hidePassword': 'Hide password',
      'login': 'Log in',
      'register': 'Register',
      'registerPrompt': 'No account yet? Register',
      'loginPrompt': 'Already have an account? Log in',
      'emailInvalid': 'Enter a valid email address.',
      'passwordTooShort': 'Password must be at least 6 characters.',
      'serverConnectionFailed': 'Connection to the server failed.',
      'newWeightRecord': 'New weight record!',
      'newVolumeRecord': 'New volume PR!',
      'previous': 'previous',
      'recordDetail': '{new} {unit} (previous: {old} {unit})',
      'volumeUnit': '{unit} reps',
    },
    'es': {
      'language': 'Idioma',
      'theme': 'Tema',
      'themeMode': 'Apariencia',
      'themeTeal': 'Verde azulado',
      'themeForest': 'Bosque',
      'themeOcean': 'Océano',
      'themeEmber': 'Brasa',
      'themeBerry': 'Baya',
      'themeModeSystem': 'Sistema',
      'themeModeLight': 'Claro',
      'themeModeDark': 'Oscuro',
      'exercises': 'Máquinas',
      'trainingPlans': 'Planes',
      'calendar': 'Calendario',
      'server': 'Servidor',
      'local': 'Local',
      'newExercise': 'Nueva máquina',
      'exerciseHint': 'p. ej. prensa de piernas, jalón...',
      'cancel': 'Cancelar',
      'save': 'Guardar',
      'deleteQuestion': '¿Eliminar?',
      'deleteExerciseMessage': '¿Eliminar "{name}" y todas las entradas?',
      'delete': 'Eliminar',
      'exerciseDeleted': '"{name}" eliminada',
      'undo': 'Deshacer',
      'exportAll': 'Exportar todo',
      'logout': 'Cerrar sesión',
      'pendingSync': '{count} cambios esperan sincronización.',
      'offlineMode': 'Modo sin conexión: los cambios se guardan localmente.',
      'syncNow': 'Sincronizar',
      'refresh': 'Actualizar',
      'emptyExercises': 'Aún no hay máquinas.\nToca + para añadir una.',
      'emptyTrainingPlans':
          'Aún no hay planes.\nToca + para combinar máquinas en una ruta.',
      'newTrainingPlan': 'Nuevo plan',
      'trainingPlanHint': 'p. ej. tren superior, día de empuje...',
      'createExercisesFirst': 'Crea máquinas antes de construir un plan.',
      'trainingPlanProgress': '{completed} de {total} máquinas completadas',
      'trainingStop': 'Parada {index}',
      'currentTrainingStop': 'Parada actual',
      'finishTrainingPlan': 'Guardar plan',
      'archiveTrainingPlan': 'Archivar plan',
      'shareTrainingPlan': 'Compartir entrenamiento',
      'shareOnInstagram': 'Compartir en Instagram',
      'trainingPlanCompletedTitle': 'Entrenamiento completado',
      'trainingPlanCompletedMessage':
          'Comparte tu resultado como imagen. Elige Instagram en el menú de compartir para publicarlo.',
      'trainingPlanShareHeadline': 'ENTRENAMIENTO COMPLETADO',
      'trainingPlanShareSubtitle': 'Buena ronda, bien registrada.',
      'trainingPlanShareSummary':
          '{exercises} máquinas · {reps} repeticiones · {volume} {unit} volumen',
      'trainingPlanShareCaption':
          'Entrenamiento completado: {plan}\n{exercises} máquinas, {reps} repeticiones, {volume} {unit} volumen. #fitness #training',
      'done': 'Listo',
      'trainingPlanRuns': '{count} rondas',
      'trainingPlanRun': 'Ronda del {date}',
      'resetTrainingPlan': 'Restablecer plan',
      'deletedExercise': 'Máquina eliminada',
      'addTraining': 'Añadir entrenamiento',
      'weightKg': 'Peso (kg)',
      'weightUnit': 'Unidad de peso',
      'weightLabel': 'Peso ({unit})',
      'reps': 'Repeticiones',
      'date': 'Fecha',
      'invalidEntry': 'Introduce valores válidos (peso > 0, repeticiones > 0).',
      'personalRecord': '¡Récord personal!',
      'keepGoing': '¡Sigue así!',
      'exportCsv': 'Exportar CSV',
      'emptyEntries': 'Aún no hay entradas.\nToca + para añadir peso.',
      'entryDeleted': '{weight} {unit} x {reps} repeticiones eliminadas',
      'entryTitle': '{weight} {unit} × {reps} repeticiones',
      'trainingCalendar': 'Calendario de entrenamiento',
      'password': 'Contraseña',
      'showPassword': 'Mostrar contraseña',
      'hidePassword': 'Ocultar contraseña',
      'login': 'Iniciar sesión',
      'register': 'Registrarse',
      'registerPrompt': '¿No tienes cuenta? Regístrate',
      'loginPrompt': '¿Ya tienes cuenta? Inicia sesión',
      'emailInvalid': 'Introduce una dirección de correo válida.',
      'passwordTooShort': 'La contraseña debe tener al menos 6 caracteres.',
      'serverConnectionFailed': 'Error al conectar con el servidor.',
      'newWeightRecord': '¡Nuevo récord de peso!',
      'newVolumeRecord': '¡Nuevo PR de volumen!',
      'previous': 'antes',
      'recordDetail': '{new} {unit} (antes: {old} {unit})',
      'volumeUnit': '{unit} rep',
    },
  };

  static const Map<String, String> _defaultExerciseKeyByGermanName = {
    'Latzug': 'latPulldown',
    'Brustpresse': 'chestPress',
    'Beinpresse': 'legPress',
    'Beinstrecker': 'legExtension',
    'Beinbeuger': 'legCurl',
    'Schulterpresse': 'shoulderPress',
    'Rudermaschine': 'rowingMachine',
    'Butterfly': 'pecDeck',
    'Reverse Butterfly': 'reversePecDeck',
    'Kabelzug': 'cableMachine',
    'Bauchmaschine': 'abMachine',
    'Rückenstrecker': 'backExtension',
    'Adduktorenmaschine': 'adductorMachine',
    'Abduktorenmaschine': 'abductorMachine',
    'Laufband': 'treadmill',
    'Ergometer': 'ergometer',
  };

  static const Map<String, Map<String, String>> _defaultExerciseNames = {
    'de': {
      'latPulldown': 'Latzug',
      'chestPress': 'Brustpresse',
      'legPress': 'Beinpresse',
      'legExtension': 'Beinstrecker',
      'legCurl': 'Beinbeuger',
      'shoulderPress': 'Schulterpresse',
      'rowingMachine': 'Rudermaschine',
      'pecDeck': 'Butterfly',
      'reversePecDeck': 'Reverse Butterfly',
      'cableMachine': 'Kabelzug',
      'abMachine': 'Bauchmaschine',
      'backExtension': 'Rückenstrecker',
      'adductorMachine': 'Adduktorenmaschine',
      'abductorMachine': 'Abduktorenmaschine',
      'treadmill': 'Laufband',
      'ergometer': 'Ergometer',
    },
    'en': {
      'latPulldown': 'Lat pulldown',
      'chestPress': 'Chest press',
      'legPress': 'Leg press',
      'legExtension': 'Leg extension',
      'legCurl': 'Leg curl',
      'shoulderPress': 'Shoulder press',
      'rowingMachine': 'Rowing machine',
      'pecDeck': 'Pec deck',
      'reversePecDeck': 'Reverse pec deck',
      'cableMachine': 'Cable machine',
      'abMachine': 'Ab machine',
      'backExtension': 'Back extension',
      'adductorMachine': 'Adductor machine',
      'abductorMachine': 'Abductor machine',
      'treadmill': 'Treadmill',
      'ergometer': 'Stationary bike',
    },
    'es': {
      'latPulldown': 'Jalón al pecho',
      'chestPress': 'Press de pecho',
      'legPress': 'Prensa de piernas',
      'legExtension': 'Extensión de piernas',
      'legCurl': 'Curl de piernas',
      'shoulderPress': 'Press de hombros',
      'rowingMachine': 'Máquina de remo',
      'pecDeck': 'Contractora de pecho',
      'reversePecDeck': 'Contractora inversa',
      'cableMachine': 'Máquina de poleas',
      'abMachine': 'Máquina abdominal',
      'backExtension': 'Extensión lumbar',
      'adductorMachine': 'Máquina de aductores',
      'abductorMachine': 'Máquina de abductores',
      'treadmill': 'Cinta de correr',
      'ergometer': 'Bicicleta estática',
    },
  };
}

class AppLocaleScope extends InheritedWidget {
  const AppLocaleScope({
    super.key,
    required this.locale,
    required this.setLocale,
    required this.theme,
    required this.setTheme,
    required this.themeMode,
    required this.setThemeMode,
    required this.weightUnit,
    required this.setWeightUnit,
    required super.child,
  });

  final Locale locale;
  final ValueChanged<Locale> setLocale;
  final AppTheme theme;
  final ValueChanged<AppTheme> setTheme;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> setThemeMode;
  final WeightUnit weightUnit;
  final ValueChanged<WeightUnit> setWeightUnit;

  static AppLocaleScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppLocaleScope>();
    assert(scope != null, 'AppLocaleScope not found in widget tree');
    return scope!;
  }

  @override
  bool updateShouldNotify(AppLocaleScope oldWidget) {
    return locale != oldWidget.locale ||
        theme != oldWidget.theme ||
        themeMode != oldWidget.themeMode ||
        weightUnit != oldWidget.weightUnit;
  }
}

class ThemeMenuButton extends StatelessWidget {
  const ThemeMenuButton({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppLocaleScope.of(context);
    final strings = AppLocalizations.of(context);

    return PopupMenuButton<Object>(
      icon: const Icon(Icons.palette_outlined),
      tooltip: strings.theme,
      onSelected: (value) {
        switch (value) {
          case AppTheme theme:
            scope.setTheme(theme);
          case ThemeMode themeMode:
            scope.setThemeMode(themeMode);
        }
      },
      itemBuilder: (context) {
        return [
          PopupMenuItem<Object>(
            enabled: false,
            child: Text(
              strings.theme,
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ),
          ...AppTheme.values.map((theme) {
            final selected = theme == scope.theme;
            return PopupMenuItem<Object>(
              value: theme,
              child: Row(
                children: [
                  Icon(selected ? Icons.check : Icons.circle, size: 18),
                  const SizedBox(width: 12),
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: theme.seedColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(strings.themeName(theme)),
                ],
              ),
            );
          }),
          const PopupMenuDivider(),
          PopupMenuItem<Object>(
            enabled: false,
            child: Text(
              strings.themeMode,
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ),
          ...ThemeMode.values.map((themeMode) {
            final selected = themeMode == scope.themeMode;
            return PopupMenuItem<Object>(
              value: themeMode,
              child: Row(
                children: [
                  Icon(
                    selected
                        ? Icons.check
                        : switch (themeMode) {
                          ThemeMode.light => Icons.light_mode_outlined,
                          ThemeMode.dark => Icons.dark_mode_outlined,
                          ThemeMode.system => Icons.brightness_auto_outlined,
                        },
                    size: 18,
                  ),
                  const SizedBox(width: 12),
                  Text(strings.themeModeName(themeMode)),
                ],
              ),
            );
          }),
        ];
      },
    );
  }
}

class WeightUnitMenuButton extends StatelessWidget {
  const WeightUnitMenuButton({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppLocaleScope.of(context);
    final strings = AppLocalizations.of(context);

    return PopupMenuButton<WeightUnit>(
      icon: const Icon(Icons.monitor_weight_outlined),
      tooltip: strings.weightUnit,
      initialValue: scope.weightUnit,
      onSelected: scope.setWeightUnit,
      itemBuilder: (context) {
        return WeightUnit.values.map((unit) {
          final selected = unit == scope.weightUnit;
          return PopupMenuItem(
            value: unit,
            child: Row(
              children: [
                Icon(
                  selected ? Icons.check : Icons.monitor_weight_outlined,
                  size: 18,
                ),
                const SizedBox(width: 12),
                Text(unit.label),
              ],
            ),
          );
        }).toList();
      },
    );
  }
}

class LanguageMenuButton extends StatelessWidget {
  const LanguageMenuButton({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppLocaleScope.of(context);
    final strings = AppLocalizations.of(context);

    return PopupMenuButton<Locale>(
      icon: const Icon(Icons.language),
      tooltip: strings.language,
      initialValue: scope.locale,
      onSelected: scope.setLocale,
      itemBuilder: (context) {
        return AppLocalizations.supportedLocales.map((locale) {
          final selected = locale.languageCode == scope.locale.languageCode;
          return PopupMenuItem(
            value: locale,
            child: Row(
              children: [
                Icon(selected ? Icons.check : Icons.language, size: 18),
                const SizedBox(width: 12),
                Text(AppLocalizations.languageName(locale)),
              ],
            ),
          );
        }).toList();
      },
    );
  }
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return AppLocalizations.supportedLocales.any(
      (supportedLocale) => supportedLocale.languageCode == locale.languageCode,
    );
  }

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
