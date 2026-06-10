import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'database/database_helper.dart';
import 'database/local_cache.dart';
import 'screens/auth_screen.dart';
import 'screens/exercise_list_screen.dart';
import 'screens/calendar_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('de_DE');
  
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
      debugPrint('✓ Boot validation success: loaded ${exercises.length} exercises');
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

class FitnessTrackerApp extends StatelessWidget {
  const FitnessTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fitness Tracker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.teal,
        useMaterial3: true,
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.teal,
        useMaterial3: true,
        brightness: Brightness.dark,
      ),
      home: const _AuthGate(),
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
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }
        return ValueListenableBuilder<bool>(
          valueListenable: DatabaseHelper().loggedIn,
          builder: (context, isLoggedIn, _) {
            return isLoggedIn ? const HomeScreen() : const AuthScreen();
          },
        );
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
    ExerciseListScreen(),
    CalendarScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.fitness_center),
            label: 'Geräte',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month),
            label: 'Kalender',
          ),
        ],
      ),
    );
  }
}
