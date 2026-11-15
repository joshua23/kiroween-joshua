import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/progress.dart';

/// Key-value persistence in the browser (localStorage via shared_preferences).
abstract class KeyValue {
  String? getString(String key);
  Future<void> setString(String key, String value);
  Future<void> remove(String key);
}

class PrefsKeyValue implements KeyValue {
  PrefsKeyValue(this.prefs);
  final SharedPreferences prefs;
  @override
  String? getString(String key) => prefs.getString(key);
  @override
  Future<void> setString(String key, String value) => prefs.setString(key, value);
  @override
  Future<void> remove(String key) => prefs.remove(key);
}

class MemoryKeyValue implements KeyValue {
  final Map<String, String> data = {};
  @override
  String? getString(String key) => data[key];
  @override
  Future<void> setString(String key, String value) async => data[key] = value;
  @override
  Future<void> remove(String key) async => data.remove(key);
}

class LocalStore {
  LocalStore(this.kv);
  final KeyValue kv;

  static const _progressKey = 'kiroween.progress.v1';
  static const _localeKey = 'kiroween.locale';
  static const _queueKey = 'kiroween.pending.v1';

  /// Reads progress; corrupt JSON is discarded (returns empty progress).
  Progress loadProgress() {
    final raw = kv.getString(_progressKey);
    if (raw == null) return Progress.empty;
    try {
      return Progress.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      kv.remove(_progressKey);
      return Progress.empty;
    }
  }

  Future<void> saveProgress(Progress p) => kv.setString(_progressKey, jsonEncode(p.toJson()));

  String? loadLocale() => kv.getString(_localeKey);
  Future<void> saveLocale(String code) => kv.setString(_localeKey, code);

  /// Queue of failed remote inserts: `{table, row}` maps.
  List<Map<String, dynamic>> loadQueue() {
    final raw = kv.getString(_queueKey);
    if (raw == null) return [];
    try {
      return [for (final e in jsonDecode(raw) as List) Map<String, dynamic>.from(e as Map)];
    } catch (_) {
      kv.remove(_queueKey);
      return [];
    }
  }

  Future<void> saveQueue(List<Map<String, dynamic>> q) {
    // Keep the queue bounded so a long offline session cannot grow storage forever.
    final bounded = q.length > 200 ? q.sublist(q.length - 200) : q;
    return kv.setString(_queueKey, jsonEncode(bounded));
  }
}
