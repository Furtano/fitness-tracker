import 'package:shared_preferences/shared_preferences.dart';

import 'key_value_store.dart';

class _WebKeyValueStore implements KeyValueStore {
  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();

  @override
  Future<void> clear() => _prefs.clear();

  @override
  Future<int?> getInt(String key) => _prefs.getInt(key);

  @override
  Future<String?> getString(String key) => _prefs.getString(key);

  @override
  Future<void> remove(String key) => _prefs.remove(key);

  @override
  Future<void> setInt(String key, int value) => _prefs.setInt(key, value);

  @override
  Future<void> setString(String key, String value) => _prefs.setString(key, value);
}

KeyValueStore createStore() => _WebKeyValueStore();
