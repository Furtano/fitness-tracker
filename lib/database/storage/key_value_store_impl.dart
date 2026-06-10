import 'key_value_store.dart';

Never _unsupported() {
  throw UnsupportedError('No local key-value store implementation for this platform.');
}

KeyValueStore createStore() => _unsupported();
