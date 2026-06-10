import 'key_value_store_impl.dart'
    if (dart.library.io) 'key_value_store_io.dart'
    if (dart.library.html) 'key_value_store_web.dart';

abstract class KeyValueStore {
  Future<String?> getString(String key);
  Future<void> setString(String key, String value);
  Future<int?> getInt(String key);
  Future<void> setInt(String key, int value);
  Future<void> remove(String key);
  Future<void> clear();
}

KeyValueStore createKeyValueStore() => createStore();
