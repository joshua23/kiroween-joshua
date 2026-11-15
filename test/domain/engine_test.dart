import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kiroween/domain/engine.dart';
import 'package:kiroween/domain/models.dart';
import 'package:kiroween/domain/session.dart';
import 'package:kiroween/domain/solver.dart';

import 'gen.dart';

const iterations = 200;

Rule _r(String id, Condition when, Effect then,
        {bool enabled = true, List<Condition> alts = const [], List<Effect> opts = const []}) =>
    Rule(
        id: id,
        category: RuleCategory.legal,
        when: when,
        then: then,
        enabled: enabled,
        alternatives: alts,
        effectOptions: opts);

LevelDef _lvl(List<Rule> rules,
        {Set<RuleOpKind>? ops, Set<String> locked = const {}, Map<String, int>? facts, Goal? goal}) =>
    LevelDef(
      number: 1,
      theme: LevelTheme.creation,
      zoneId: 't',
      initialFacts: facts ?? const {'x': 0},
      initialRules: rules,
      goal: goal ?? const Goal(Condition('y', Cmp.gte, 1)),
      allowedOps: ops ?? RuleOpKind.values.toSet(),
      lockedRuleIds: locked,
      maxEdits: 3,
      thresholdCandidates: const [0, 1, 5],
    );

void main() {
  group('evaluate', () {
    test('empty rule list leaves initial facts', () {
      final l = _lvl(const []);
      final r = evaluate(l, const []);
      expect(r.facts, {'x': 0});
      expect(r.goalReached, isFalse);
      expect(r.contradictions, isEmpty);
    });

    test('chains to a fixpoint', () {
      final rules = [
        _r('a', const Condition('x', Cmp.gte, 0), const Effect('z', 1)),
        _r('b', const Condition('z', Cmp.gte, 1), const Effect('y', 1)),
      ];
      final r = evaluate(_lvl(rules), rules);
      expect(r.facts['y'], 1);
      expect(r.goalReached, isTrue);
    });

    test('contradiction is reported and the later rule wins', () {
      final rules = [
        _r('a', const Condition('x', Cmp.gte, 0), const Effect('y', 1)),
        _r('b', const Condition('x', Cmp.gte, 0), const Effect('y', 0)),
      ];
      final r = evaluate(_lvl(rules), rules);
      expect(r.facts['y'], 0);
      expect(r.contradictions.single.fact, 'y');
      expect(r.contradictions.single.ruleIdA, 'a');
      expect(r.contradictions.single.ruleIdB, 'b');
    });

    test('oscillating rules terminate', () {
      final rules = [
        _r('a', const Condition('x', Cmp.eq, 0), const Effect('x', 1)),
        _r('b', const Condition('x', Cmp.eq, 1), const Effect('x', 0)),
      ];
      expect(() => evaluate(_lvl(rules), rules), returnsNormally);
    });

    test('disabled rules do not fire', () {
      final rules = [
        _r('a', const Condition('x', Cmp.gte, 0), const Effect('y', 1), enabled: false),
      ];
      expect(evaluate(_lvl(rules), rules).goalReached, isFalse);
    });
  });

  group('applyEdit: five ops', () {
    final base = _r('a', const Condition('x', Cmp.gte, 3), const Effect('y', 0),
        enabled: true,
        alts: const [Condition('x', Cmp.gte, 0)],
        opts: const [Effect('y', 0), Effect('y', 1)]);
    final l = _lvl([base]);

    test('toggle', () {
      final r = applyEdit(l, [base], const RuleEdit(RuleOpKind.toggle, 'a')) as Applied;
      expect(r.rules.single.enabled, isFalse);
    });
    test('setThreshold in range and out of range', () {
      final r = applyEdit(l, [base], const RuleEdit(RuleOpKind.setThreshold, 'a', 1)) as Applied;
      expect(r.rules.single.when.value, 1);
      final bad = applyEdit(l, [base], const RuleEdit(RuleOpKind.setThreshold, 'a', 101));
      expect((bad as Rejected).reason, RejectReason.argOutOfRange);
    });
    test('swapEffect', () {
      final r = applyEdit(l, [base], const RuleEdit(RuleOpKind.swapEffect, 'a', 1)) as Applied;
      expect(r.rules.single.then, const Effect('y', 1));
      final bad = applyEdit(l, [base], const RuleEdit(RuleOpKind.swapEffect, 'a', 2));
      expect((bad as Rejected).reason, RejectReason.argOutOfRange);
    });
    test('relaxCondition consumes alternatives', () {
      final r = applyEdit(l, [base], const RuleEdit(RuleOpKind.relaxCondition, 'a')) as Applied;
      expect(r.rules.single.when, const Condition('x', Cmp.gte, 0));
      final again = applyEdit(l, r.rules, const RuleEdit(RuleOpKind.relaxCondition, 'a'));
      expect((again as Rejected).reason, RejectReason.noAlternative);
    });
    test('removeRule', () {
      final r = applyEdit(l, [base], const RuleEdit(RuleOpKind.removeRule, 'a')) as Applied;
      expect(r.rules, isEmpty);
    });
    test('locked, unknown and disallowed', () {
      final locked = _lvl([base], locked: {'a'});
      expect((applyEdit(locked, [base], const RuleEdit(RuleOpKind.toggle, 'a')) as Rejected).reason,
          RejectReason.ruleLocked);
      expect((applyEdit(l, [base], const RuleEdit(RuleOpKind.toggle, 'zz')) as Rejected).reason,
          RejectReason.unknownRule);
      final noToggle = _lvl([base], ops: {RuleOpKind.removeRule});
      expect((applyEdit(noToggle, [base], const RuleEdit(RuleOpKind.toggle, 'a')) as Rejected).reason,
          RejectReason.opNotAllowed);
    });
    test('duplicate thresholds: setting the same value is a no-op edit', () {
      final r = applyEdit(l, [base], const RuleEdit(RuleOpKind.setThreshold, 'a', 3)) as Applied;
      expect(r.rules.single, base);
    });
  });

  // Feature: superintelligence-kiroween-game, Property 1: Evaluation is deterministic
  test('Property 1: evaluation is deterministic', () {
    final rng = Random(1);
    for (var i = 0; i < iterations; i++) {
      final l = randomLevel(rng);
      expect(evaluate(l, l.initialRules), evaluate(l, l.initialRules));
    }
  });

  // Feature: superintelligence-kiroween-game, Property 2: Disallowed edits are rejected without change
  test('Property 2: disallowed edits are rejected without change', () {
    final rng = Random(2);
    for (var i = 0; i < iterations; i++) {
      final l = randomLevel(rng);
      final before = List<Rule>.of(l.initialRules);
      final e = randomEdit(rng, l, l.initialRules);
      final target = l.initialRules.where((r) => r.id == e.ruleId);
      final disallowed = target.isEmpty || !l.opsFor(target.first).contains(e.op);
      final res = applyEdit(l, l.initialRules, e);
      if (disallowed) expect(res, isA<Rejected>());
      expect(l.initialRules, before);
    }
  });

  // Feature: superintelligence-kiroween-game, Property 3: Completion matches the Goal
  // Feature: superintelligence-kiroween-game, Property 4: Undo round trip
  test('Properties 3 and 4: completion matches goal; undo round trip', () {
    final rng = Random(3);
    for (var i = 0; i < iterations; i++) {
      final l = randomLevel(rng);
      var s = LevelSession.start(l);
      for (var k = 0; k < 4; k++) {
        final before = s.rules;
        final next = s.apply(randomEdit(rng, l, s.rules));
        expect(next.completed, evaluate(l, next.rules).goalReached);
        if (next.lastReject == null && next.history.length > s.history.length) {
          expect(next.undo().rules, before);
        } else {
          expect(next.rules, before);
        }
        s = next;
      }
    }
  });

  // Feature: superintelligence-kiroween-game, Property 10: Solver finds shortest paths
  test('Property 10: solver matches brute force', () {
    final rng = Random(10);
    int? brute(LevelDef l) {
      var frontier = [l.initialRules];
      if (evaluate(l, l.initialRules).goalReached) return 0;
      for (var d = 1; d <= l.maxEdits; d++) {
        final next = <List<Rule>>[];
        for (final rules in frontier) {
          for (final e in candidateEdits(l, rules)) {
            final r = applyEdit(l, rules, e);
            if (r is! Applied) continue;
            if (evaluate(l, r.rules).goalReached) return d;
            next.add(r.rules);
          }
        }
        frontier = next;
      }
      return null;
    }

    for (var i = 0; i < iterations; i++) {
      final l = randomLevel(rng);
      final s = solve(l);
      final b = brute(l);
      expect(s.solvable, b != null);
      if (b != null) expect(s.path.length, b);
    }
  });
}
