import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kiroween/domain/progress.dart';

void main() {
  // Feature: superintelligence-kiroween-game, Property 5: Level lock progression
  // Feature: superintelligence-kiroween-game, Property 6: Stage advance and replay stability
  test('Properties 5 and 6: unlocks and stage from play sequences', () {
    final rng = Random(5);
    for (var i = 0; i < 200; i++) {
      var p = Progress.empty;
      for (var k = 0; k < 12; k++) {
        final unlocked = [for (var n = 1; n <= 7; n++) if (p.isUnlocked(n)) n];
        final level = unlocked[rng.nextInt(unlocked.length)];
        final before = p;
        p = p.complete(level);
        if (before.completed.contains(level)) expect(p.stage, before.stage);
        expect(p.stage, min(7, p.completed.length));
        for (var n = 1; n <= 7; n++) {
          expect(p.isUnlocked(n), n == 1 || p.completed.contains(n - 1));
        }
      }
    }
  });

  // Feature: superintelligence-kiroween-game, Property 7: Gear follows stage
  test('Property 7: gear follows stage', () {
    for (var s = 0; s <= 7; s++) {
      expect(gearForStage(s), gearByStage.take(s).toList());
    }
    expect(gearForStage(7).length, 7);
  });

  // Feature: superintelligence-kiroween-game, Property 12: Sync merge is idempotent and monotone
  test('Property 12: merge is idempotent and monotone', () {
    final rng = Random(12);
    Progress rnd() {
      final c = {for (var n = 1; n <= 7; n++) if (rng.nextBool()) n};
      return Progress(completed: c, stage: c.length);
    }

    for (var i = 0; i < 200; i++) {
      final a = rnd(), b = rnd();
      final m = a.merge(b);
      expect(m.completed, {...a.completed, ...b.completed});
      expect(m.stage, greaterThanOrEqualTo(max(a.stage, b.stage)));
      expect(m.stage, lessThanOrEqualTo(7));
      expect(m.merge(b), m);
      expect(m.merge(a), m);
      expect(Progress.fromJson(m.toJson()), m);
    }
  });
}
