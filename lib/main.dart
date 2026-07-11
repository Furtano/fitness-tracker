import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'database/local_cache.dart';
import 'l10n/app_localizations.dart';
import 'screens/exercise_list_screen.dart';
import 'screens/calendar_screen.dart';
import 'screens/training_plan_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();

  // Force load and validate cache from disk before anything else
  await _bootValidation();

  runApp(const FitnessTrackerApp());
}

Future<void> _bootValidation() async {
  final cache = LocalCache();

  debugPrint('🔄 Boot validation starting...');

  // Give time for previous session's writes to flush to disk
  // Hot restart needs more time than hot reload
  await Future.delayed(const Duration(milliseconds: 1000));

  // Try to load with retries
  for (int attempt = 0; attempt < 3; attempt++) {
    try {
      final exercises = await cache.getExercises();
      debugPrint(
        '✓ Boot validation success: loaded ${exercises.length} exercises',
      );
      return;
    } catch (e) {
      debugPrint('✗ Boot validation attempt ${attempt + 1} failed: $e');
      if (attempt < 2) {
        await Future.delayed(Duration(milliseconds: 500 * (attempt + 1)));
      }
    }
  }
  debugPrint('⚠ Boot validation failed after 3 attempts, continuing anyway');
}

class FitnessTrackerApp extends StatefulWidget {
  const FitnessTrackerApp({super.key});

  @override
  State<FitnessTrackerApp> createState() => _FitnessTrackerAppState();
}

class _FitnessTrackerAppState extends State<FitnessTrackerApp> {
  static const _localeKey = 'app_locale';
  static const _themeKey = 'app_theme';
  static const _themeModeKey = 'theme_mode';
  static const _weightUnitKey = 'weight_unit';

  final _prefs = SharedPreferencesAsync();
  Locale _locale = const Locale('de');
  AppTheme _theme = AppTheme.teal;
  ThemeMode _themeMode = ThemeMode.system;
  WeightUnit _weightUnit = WeightUnit.kg;

  @override
  void initState() {
    super.initState();
    _loadLocale();
  }

  Future<void> _loadLocale() async {
    final languageCode = await _prefs.getString(_localeKey);
    final storedTheme = await _prefs.getString(_themeKey);
    final storedThemeMode = await _prefs.getString(_themeModeKey);
    final storedUnit = await _prefs.getString(_weightUnitKey);
    if (!mounted) return;

    final locale =
        languageCode != null &&
                AppLocalizations.supportedLocales.any(
                  (locale) => locale.languageCode == languageCode,
                )
            ? Locale(languageCode)
            : _locale;
    setState(() {
      _locale = locale;
      _theme = _parseTheme(storedTheme) ?? _theme;
      _themeMode = _parseThemeMode(storedThemeMode) ?? _themeMode;
      _weightUnit =
          _parseWeightUnit(storedUnit) ??
          AppLocalizations(locale).defaultWeightUnit;
    });
  }

  Future<void> _setLocale(Locale locale) async {
    if (locale.languageCode == _locale.languageCode) return;
    final defaultUnit = AppLocalizations(locale).defaultWeightUnit;
    setState(() {
      _locale = locale;
      _weightUnit = defaultUnit;
    });
    await _prefs.setString(_localeKey, locale.languageCode);
    await _prefs.setString(_weightUnitKey, defaultUnit.name);
  }

  Future<void> _setTheme(AppTheme theme) async {
    if (theme == _theme) return;
    setState(() => _theme = theme);
    await _prefs.setString(_themeKey, theme.name);
  }

  Future<void> _setThemeMode(ThemeMode themeMode) async {
    if (themeMode == _themeMode) return;
    setState(() => _themeMode = themeMode);
    await _prefs.setString(_themeModeKey, themeMode.name);
  }

  Future<void> _setWeightUnit(WeightUnit unit) async {
    if (unit == _weightUnit) return;
    setState(() => _weightUnit = unit);
    await _prefs.setString(_weightUnitKey, unit.name);
  }

  WeightUnit? _parseWeightUnit(String? value) {
    if (value == null) return null;
    for (final unit in WeightUnit.values) {
      if (unit.name == value) return unit;
    }
    return null;
  }

  AppTheme? _parseTheme(String? value) {
    if (value == null) return null;
    for (final theme in AppTheme.values) {
      if (theme.name == value) return theme;
    }
    return null;
  }

  ThemeMode? _parseThemeMode(String? value) {
    if (value == null) return null;
    for (final themeMode in ThemeMode.values) {
      if (themeMode.name == value) return themeMode;
    }
    return null;
  }

  ThemeData _buildTheme(AppTheme theme, Brightness brightness) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: theme.seedColor,
      brightness: brightness,
    );

    return ThemeData(
      colorScheme: colorScheme,
      useMaterial3: true,
      brightness: brightness,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
      ),
      navigationBarTheme: NavigationBarThemeData(
        indicatorColor: colorScheme.secondaryContainer,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppLocaleScope(
      locale: _locale,
      setLocale: _setLocale,
      theme: _theme,
      setTheme: _setTheme,
      themeMode: _themeMode,
      setThemeMode: _setThemeMode,
      weightUnit: _weightUnit,
      setWeightUnit: _setWeightUnit,
      child: MaterialApp(
        title: 'Fitness Tracker',
        debugShowCheckedModeBanner: false,
        locale: _locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: _buildTheme(_theme, Brightness.light),
        darkTheme: _buildTheme(_theme, Brightness.dark),
        themeMode: _themeMode,
        home: const _AuthGate(),
      ),
    );
  }
}

class _AuthGate extends StatefulWidget {
  const _AuthGate();

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  late Future<void> _bootFuture;

  @override
  void initState() {
    super.initState();
    _bootFuture = _ensureCacheLoaded();
  }

  Future<void> _ensureCacheLoaded() async {
    final cache = LocalCache();
    await cache.getExercises();
    await cache.getTrainingPlans();
    await cache.getTrainingDays();
    // Small delay to ensure all disk ops are settled
    await Future.delayed(const Duration(milliseconds: 300));
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _bootFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return const HomeScreen();
      },
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  final _screens = const [
    TrainingPlanScreen(),
    ExerciseListScreen(),
    CalendarScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);

    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.route),
            label: strings.trainingPlans,
          ),
          NavigationDestination(
            icon: const Icon(Icons.fitness_center),
            label: strings.exercises,
          ),
          NavigationDestination(
            icon: const Icon(Icons.calendar_month),
            label: strings.calendar,
          ),
        ],
      ),
    );
  }
}
