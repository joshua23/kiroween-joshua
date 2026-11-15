import '../domain/models.dart';
import '../domain/progress.dart';
import 'local_store.dart';
import 'remote.dart';

/// Local-first progress. Every change is written to the device first, then
/// to Supabase. Failed remote writes are queued and retried on [sync].
class ProgressRepository {
  ProgressRepository(this.local, this.remote);
  final LocalStore local;
  final Remote remote;

  Progress get current => local.loadProgress();

  Future<Progress> save(Progress p) async {
    await local.saveProgress(p);
    if (!remote.available) return p;
    try {
      await remote.upsertProgress(p);
    } catch (_) {
      await _enqueue({'table': 'progress'});
    }
    return p;
  }

  Future<void> logEdit(int level, RuleEdit edit) =>
      _insertOrQueue('ai_rules', {'level': level, 'edit': edit.toJson()});

  Future<void> logTurn(int level, String line, bool fallback) => _insertOrQueue('ai_turns', {
        'level': level,
        'line': line.length > 280 ? line.substring(0, 280) : line,
        'is_fallback': fallback,
      });

  Future<void> _insertOrQueue(String table, Map<String, dynamic> row) async {
    if (!remote.available) {
      await _enqueue({'table': table, 'row': row});
      return;
    }
    try {
      await remote.insert(table, row);
    } catch (_) {
      await _enqueue({'table': table, 'row': row});
    }
  }

  Future<void> _enqueue(Map<String, dynamic> item) async {
    final q = local.loadQueue()..add(item);
    await local.saveQueue(q);
  }

  /// Merges remote and local progress (set union, max stage), writes the
  /// result to both, then flushes queued inserts. Safe to call repeatedly.
  Future<Progress> sync() async {
    var merged = local.loadProgress();
    if (!remote.available) return merged;
    try {
      final remoteP = await remote.fetchProgress();
      if (remoteP != null) merged = merged.merge(remoteP);
      await local.saveProgress(merged);
      await remote.upsertProgress(merged);
    } catch (_) {
      return merged;
    }
    final q = local.loadQueue();
    final left = <Map<String, dynamic>>[];
    for (final item in q) {
      final table = item['table'] as String?;
      if (table == 'progress' || table == null) continue; // covered by upsert above
      try {
        await remote.insert(table, Map<String, dynamic>.from(item['row'] as Map));
      } catch (_) {
        left.add(item);
      }
    }
    await local.saveQueue(left);
    return merged;
  }
}
