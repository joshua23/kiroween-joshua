import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/env.dart';
import '../domain/progress.dart';

/// Narrow interface over the backend so the app and tests can run without it.
abstract class Remote {
  bool get available;
  Future<Progress?> fetchProgress();
  Future<void> upsertProgress(Progress p);
  Future<void> insert(String table, Map<String, dynamic> row);

  /// Calls the `warden-chat` Edge Function. Returns the decoded JSON body.
  Future<Map<String, dynamic>> wardenChat(Map<String, dynamic> body);
}

class OfflineRemote implements Remote {
  const OfflineRemote();
  @override
  bool get available => false;
  @override
  Future<Progress?> fetchProgress() async => null;
  @override
  Future<void> upsertProgress(Progress p) async => throw StateError('offline');
  @override
  Future<void> insert(String table, Map<String, dynamic> row) async => throw StateError('offline');
  @override
  Future<Map<String, dynamic>> wardenChat(Map<String, dynamic> body) async =>
      throw StateError('offline');
}

class SupabaseRemote implements Remote {
  SupabaseRemote(this.client);
  final SupabaseClient client;

  static const allowedTables = {'ai_rules', 'ai_turns'};

  String? get _uid => client.auth.currentUser?.id;

  @override
  bool get available => _uid != null;

  @override
  Future<Progress?> fetchProgress() async {
    final uid = _uid;
    if (uid == null) return null;
    final row = await client.from('progress').select().eq('user_id', uid).maybeSingle();
    if (row == null) return null;
    return Progress.fromJson({
      'completed': row['completed_levels'] as List,
      'stage': row['stage'] as int,
    });
  }

  @override
  Future<void> upsertProgress(Progress p) async {
    final uid = _uid;
    if (uid == null) throw StateError('not signed in');
    await client.from('progress').upsert({
      'user_id': uid,
      'completed_levels': p.completed.toList()..sort(),
      'stage': p.stage,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  @override
  Future<void> insert(String table, Map<String, dynamic> row) async {
    if (!allowedTables.contains(table)) throw ArgumentError('table $table');
    await client.from(table).insert(row);
  }

  @override
  Future<Map<String, dynamic>> wardenChat(Map<String, dynamic> body) async {
    final res = await client.functions.invoke('warden-chat', body: body);
    if (res.status != 200) throw StateError('status ${res.status}');
    final data = res.data;
    if (data is! Map) throw const FormatException('bad body');
    return Map<String, dynamic>.from(data);
  }
}

/// Initializes Supabase and signs in anonymously. Any failure yields offline
/// mode; the game never blocks on the backend.
Future<Remote> bootstrapRemote() async {
  if (!Env.hasSupabase) return const OfflineRemote();
  try {
    await Supabase.initialize(url: Env.supabaseUrl, publishableKey: Env.supabaseAnonKey);
    final auth = Supabase.instance.client.auth;
    if (auth.currentSession == null) {
      await auth.signInAnonymously().timeout(const Duration(seconds: 8));
    }
    return SupabaseRemote(Supabase.instance.client);
  } catch (_) {
    return const OfflineRemote();
  }
}
