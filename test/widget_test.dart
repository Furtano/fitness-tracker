import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';

import 'package:fitness_tracker/main.dart';

void main() {
  late _FakeSharedPreferencesAsync fakePreferences;

  setUp(() async {
    fakePreferences = _FakeSharedPreferencesAsync();
    SharedPreferencesAsyncPlatform.instance = fakePreferences;
    const options = SharedPreferencesOptions();
    await fakePreferences.setString(
      'cached_exercises',
      '[{"id":1,"name":"Latzug","iconCode":58933}]',
      options,
    );
    await fakePreferences.setInt('default_exercises_seed_version', 1, options);
  });

  testWidgets('App starts and renders localized root widget', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const FitnessTrackerApp());
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.byType(FitnessTrackerApp), findsOneWidget);
    expect(find.text('Geräte'), findsWidgets);
    expect(find.text('Kalender'), findsOneWidget);
  });

  testWidgets('Existing default exercises render in selected language', (
    WidgetTester tester,
  ) async {
    await fakePreferences.setString(
      'app_locale',
      'en',
      const SharedPreferencesOptions(),
    );

    await tester.pumpWidget(const FitnessTrackerApp());
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text('Lat pulldown'), findsOneWidget);
    expect(find.text('Latzug'), findsNothing);
  });
}

base class _FakeSharedPreferencesAsync extends SharedPreferencesAsyncPlatform {
  final InMemorySharedPreferencesAsync _backend =
      InMemorySharedPreferencesAsync.empty();

  @override
  Future<bool> clear(
    ClearPreferencesParameters parameters,
    SharedPreferencesOptions options,
  ) {
    return _backend.clear(parameters, options);
  }

  @override
  Future<bool?> getBool(String key, SharedPreferencesOptions options) {
    return _backend.getBool(key, options);
  }

  @override
  Future<double?> getDouble(String key, SharedPreferencesOptions options) {
    return _backend.getDouble(key, options);
  }

  @override
  Future<int?> getInt(String key, SharedPreferencesOptions options) {
    return _backend.getInt(key, options);
  }

  @override
  Future<Set<String>> getKeys(
    GetPreferencesParameters parameters,
    SharedPreferencesOptions options,
  ) {
    return _backend.getKeys(parameters, options);
  }

  @override
  Future<Map<String, Object>> getPreferences(
    GetPreferencesParameters parameters,
    SharedPreferencesOptions options,
  ) {
    return _backend.getPreferences(parameters, options);
  }

  @override
  Future<String?> getString(String key, SharedPreferencesOptions options) {
    return _backend.getString(key, options);
  }

  @override
  Future<List<String>?> getStringList(
    String key,
    SharedPreferencesOptions options,
  ) {
    return _backend.getStringList(key, options);
  }

  @override
  Future<bool> setBool(
    String key,
    bool value,
    SharedPreferencesOptions options,
  ) {
    return _backend.setBool(key, value, options);
  }

  @override
  Future<bool> setDouble(
    String key,
    double value,
    SharedPreferencesOptions options,
  ) {
    return _backend.setDouble(key, value, options);
  }

  @override
  Future<bool> setInt(String key, int value, SharedPreferencesOptions options) {
    return _backend.setInt(key, value, options);
  }

  @override
  Future<bool> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) {
    return _backend.setString(key, value, options);
  }

  @override
  Future<bool> setStringList(
    String key,
    List<String> value,
    SharedPreferencesOptions options,
  ) {
    return _backend.setStringList(key, value, options);
  }
}
