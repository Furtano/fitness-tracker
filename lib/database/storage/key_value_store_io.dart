import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'key_value_store.dart';

class _IoKeyValueStore implements KeyValueStore {
  Map<String, dynamic>? _cache;

  Future<File> _file() async {
    final dir = await getApplicationSupportDirectory();
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return File('${dir.path}/fitness_tracker_local_cache.json');
  }

  Future<Map<String, dynamic>> _readAll() async {
    if (_cache != null) return _cache!;

    final file = await _file();
    if (!await file.exists()) {
      _cache = <String, dynamic>{};
      return _cache!;
    }

    try {
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) {
        _cache = <String, dynamic>{};
        return _cache!;
      }
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        _cache = decoded;
        return _cache!;
      }
    } catch (_) {
      // Fall through and recover with empty map.
    }

    _cache = <String, dynamic>{};
    await _writeAll(_cache!);
    return _cache!;
  }

  Future<void> _writeAll(Map<String, dynamic> data) async {
    final file = await _file();
    await file.writeAsString(jsonEncode(data), flush: true);
    _cache = data;
  }

  @override
  Future<void> clear() async {
    await _writeAll(<String, dynamic>{});
  }

  @override
  Future<int?> getInt(String key) async {
    final data = await _readAll();
    final value = data[key];
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  @override
  Future<String?> getString(String key) async {
    final data = await _readAll();
    final value = data[key];
    if (value == null) return null;
    return value.toString();
  }

  @override
  Future<void> remove(String key) async {
    final data = await _readAll();
    data.remove(key);
    await _writeAll(data);
  }

  @override
  Future<void> setInt(String key, int value) async {
    final data = await _readAll();
    data[key] = value;
    await _writeAll(data);
  }

  @override
  Future<void> setString(String key, String value) async {
    final data = await _readAll();
    data[key] = value;
    await _writeAll(data);
  }
}

KeyValueStore createStore() => _IoKeyValueStore();
