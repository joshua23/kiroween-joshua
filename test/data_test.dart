import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kiroween/data/local_store.dart';
import 'package:kiroween/data/progress_repository.dart';
import 'package:kiroween/data/remote.dart';
import 'package:kiroween/data/ward_service.dart';
import 'package:kiroween/domain/engine.dart';
import 'package:kiroween/domain/models.dart';
import 'package:kiroween/domain/progress.dart';
import 'package:kiroween/l10n/content.dart';
import 'package:kiroween/state/providers.dart';

import 'domain/gen.dart';

enum Mode { ok, error, timeout, badShape, empty, tooLong, random }

class FakeRemote implements Remote {
  FakeRemote({this.mode = Mode.ok, this.up = true});
  Mode mode;
  bool up;
  Progress? remoteProgress;
  final inserts = <String, List<Map<String, dynamic>>>{};
  bool failWrites = false;
  final _rng = Random(9);

  @override
  bool get available => up;

  @override
  Future<Progress?> fetchProgress() async {
    if (failWrites) throw StateError('down');
    return remoteProgress;
  }

  @override
  Future<void> upsertProgress(Progress p) async {
    if (failWrites) throw StateError('down');
    remoteProgress = p;
  }

  @override
  Future<void> insert(String table, Map<String, dynamic> row) async {
    if (failWrites) throw StateError('down');
    (inserts[table] ??= []).add(row);
  }

  @override
  Future<Map<String, dynamic>> wardenChat(Map<String, dynamic> body) async {
    switch (mode) {
      case Mode.ok:
        return {'line': 'Bold move, citizen.', 'fallback': false};
      case Mode.error:
        throw StateError('status 500');
      case Mode.timeout:
        return Completer<Map<String, dynamic>>().future;
      case Mode.badShape:
        return {'nope': 1};
      case Mode.empty:
        return {'line': '   '};
      case Mode.tooLong:
        return {'line': 'x' * 281};
      case Mode.random:
        return {'line': String.fromCharCodes(List.generate(_rng.nextInt(50), (_) => 33 + _rng.nextInt(90)))};
    }
  }
}

void main() {
  // Feature: superintelligence-kiroween-game, Property 9: Fallback on any WARD failure
  test('Property 9: any failure yields a non-empty authored line', () async {
    for (final mode in [Mode.error, Mode.timeout, Mode.badShape, Mode.empty, Mode.tooLong]) {
      final svc = WardService(FakeRemote(mode: mode), timeout: const Duration(milliseconds: 20));
      for (final loc in ['en', 'zh']) {
        for (var level = 1; level <= 7; level++) {
          for (final ev in WardEvent.values) {
            final line = await svc.say(level: level, locale: loc, event: ev, editCount: level);
            expect(line.fallback, isTrue, reason: '$mode');
            expect(line.text.trim(), isNotEmpty);
            if (ev == WardEvent.edit || ev == WardEvent.fail) {
              expect(fallbackLines(loc, level), contains(line.text));
            }
          }
        }
      }
    }
    final offline = WardService(const OfflineRemote());
    final l = await offline.say(level: 1, locale: 'zh', event: WardEvent.intro, editCount: 0);
    expect(l.text, tr('zh', 'ward.l1.intro'));
  });

  test('a valid reply is used as-is', () async {
    final svc = WardService(FakeRemote());
    final l = await svc.say(level: 2, locale: 'en', event: WardEvent.edit, editCount: 0);
    expect(l.fallback, isFalse);
    expect(l.text, 'Bold move, citizen.');
  });

  // Feature: superintelligence-kiroween-game, Property 8: Outcomes ignore WARD output
  test('Property 8: evaluation is identical whatever WARD says', () async {
    final rng = Random(8);
    for (var i = 0; i < 100; i++) {
      final level = randomLevel(rng);
      final before = evaluate(level, level.initialRules);
      for (final mode in Mode.values) {
        await WardService(FakeRemote(mode: mode), timeout: const Duration(milliseconds: 5))
            .say(level: 1, locale: 'en', event: WardEvent.edit, editCount: i);
      }
      expect(evaluate(level, level.initialRules), before);
    }
  });

  group('ProgressRepository', () {
    test('queues failed writes and flushes on sync, merging remote', () async {
      final kv = MemoryKeyValue();
      final remote = FakeRemote()..failWrites = true;
      final repo = ProgressRepository(LocalStore(kv), remote);
      await repo.save(const Progress(completed: {1}, stage: 1));
      await repo.logEdit(1, const RuleEdit(RuleOpKind.toggle, 'x'));
      expect(LocalStore(kv).loadQueue(), isNotEmpty);

      remote
        ..failWrites = false
        ..remoteProgress = const Progress(completed: {1, 2}, stage: 2);
      final merged = await repo.sync();
      expect(merged.completed, {1, 2});
      expect(merged.stage, 2);
      expect(remote.remoteProgress, merged);
      expect(remote.inserts['ai_rules'], hasLength(1));
      expect(LocalStore(kv).loadQueue(), isEmpty);
    });

    test('corrupt local JSON is discarded', () {
      final kv = MemoryKeyValue()..data['kiroween.progress.v1'] = '{not json';
      expect(LocalStore(kv).loadProgress(), Progress.empty);
      expect(kv.data.containsKey('kiroween.progress.v1'), isFalse);
    });
  });

  // Feature: superintelligence-kiroween-game, Property 17: Locale preference round trip
  test('Property 17: locale preference round trip and initial choice', () async {
    for (final code in ['en', 'zh']) {
      final store = LocalStore(MemoryKeyValue());
      await store.saveLocale(code);
      expect(initialLocale(store.loadLocale(), 'fr'), code);
    }
    expect(initialLocale(null, 'zh'), 'zh');
    expect(initialLocale(null, 'en'), 'en');
    expect(initialLocale(null, 'de'), 'en');
    expect(initialLocale('bogus', null), 'en');
  });
}
