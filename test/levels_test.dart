import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kiroween/domain/engine.dart';
import 'package:kiroween/domain/models.dart';
import 'package:kiroween/domain/solver.dart';
import 'package:kiroween/l10n/content.dart';

List<LevelDef> loadAllLevels() {
  final files = Directory('assets/levels')
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.json'))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  return [
    for (final f in files)
      LevelDef.fromJson(jsonDecode(f.readAsStringSync()) as Map<String, dynamic>)
  ];
}

void main() {
  final levels = loadAllLevels();

  test('seven levels numbered 1-7 with the theme order', () {
    expect(levels.map((l) => l.number).toList(), [1, 2, 3, 4, 5, 6, 7]);
    expect(levels.map((l) => l.theme).toList(), [
      LevelTheme.creation, LevelTheme.creation,
      LevelTheme.speech, LevelTheme.speech,
      LevelTheme.movement, LevelTheme.movement,
      LevelTheme.combined,
    ]);
  });

  // Feature: superintelligence-kiroween-game, Property 11: All seven authored levels are solvable
  for (final level in levels) {
    test('Property 11: level ${level.number} is solvable and the path replays', () {
      expect(evaluate(level, level.initialRules).goalReached, isFalse,
          reason: 'Level ${level.number} must not start solved');
      final result = solve(level);
      expect(result.solvable, isTrue, reason: 'Level ${level.number} is not solvable');
      var rules = level.initialRules;
      for (final e in result.path) {
        final r = applyEdit(level, rules, e);
        expect(r, isA<Applied>(), reason: 'Level ${level.number}: $e rejected');
        rules = (r as Applied).rules;
      }
      expect(evaluate(level, rules).goalReached, isTrue,
          reason: 'Level ${level.number}: replay does not reach goal');
      expect(result.path.length, greaterThanOrEqualTo(2),
          reason: 'Level ${level.number} should need at least two rewrites');
    });
  }

  test('every rule, zone, goal, fact has en and zh text; 3+ fallback lines', () {
    for (final l in levels) {
      final keys = <String>[
        'zone.${l.zoneId}.name', 'zone.${l.zoneId}.blurb', 'goal.${l.number}',
        'ward.l${l.number}.intro', 'ward.l${l.number}.win',
        for (final r in l.initialRules) ...['rule.${r.id}.title', 'rule.${r.id}.flavor'],
        for (final f in l.initialFacts.keys) 'fact.$f',
      ];
      for (final k in keys) {
        for (final loc in supportedContentLocales) {
          expect(contentTable[loc]!.containsKey(k), isTrue, reason: '$loc missing $k');
        }
      }
      for (final loc in supportedContentLocales) {
        expect(fallbackLines(loc, l.number).length, greaterThanOrEqualTo(3));
      }
    }
  });

  test('zone and rule text use fictional names only', () {
    const denylist = [
      'china', 'america', 'usa', 'russia', 'iran', 'korea', 'india', 'japan',
      'germany', 'france', 'israel', 'taiwan', 'tibet', 'ukraine', 'britain',
      '中国', '美国', '俄罗斯', '朝鲜', '韩国', '日本', '印度', '台湾', '西藏', '伊朗',
    ];
    for (final table in contentTable.values) {
      for (final v in table.values) {
        final lower = v.toLowerCase();
        for (final bad in denylist) {
          expect(lower.contains(bad), isFalse, reason: 'Real place "$bad" in "$v"');
        }
      }
    }
  });
}
