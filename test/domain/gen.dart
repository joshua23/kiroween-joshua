import 'dart:math';

import 'package:kiroween/domain/models.dart';

/// Small random level generator for property tests (seeded, reproducible).
LevelDef randomLevel(Random rng, {int maxRules = 4}) {
  const facts = ['a', 'b', 'c'];
  Condition cond() => Condition(facts[rng.nextInt(3)],
      Cmp.values[rng.nextInt(Cmp.values.length)], rng.nextInt(4));
  Effect eff() => Effect(facts[rng.nextInt(3)], rng.nextInt(4));

  final n = rng.nextInt(maxRules + 1);
  final rules = <Rule>[
    for (var i = 0; i < n; i++)
      Rule(
        id: 'r$i',
        category: RuleCategory.values[rng.nextInt(3)],
        when: cond(),
        then: eff(),
        enabled: rng.nextBool(),
        alternatives: [for (var k = 0; k < rng.nextInt(2); k++) cond()],
        effectOptions: [for (var k = 0; k < rng.nextInt(3); k++) eff()],
      )
  ];
  final ops = {
    for (final o in RuleOpKind.values)
      if (rng.nextBool()) o
  };
  return LevelDef(
    number: 1,
    theme: LevelTheme.creation,
    zoneId: 'test',
    initialFacts: {for (final f in facts) f: rng.nextInt(4)},
    initialRules: rules,
    goal: Goal(cond()),
    allowedOps: ops,
    lockedRuleIds: {
      for (final r in rules)
        if (rng.nextInt(4) == 0) r.id
    },
    maxEdits: 1 + rng.nextInt(2),
    thresholdCandidates: const [0, 1, 2, 3],
  );
}

RuleEdit randomEdit(Random rng, LevelDef level, List<Rule> rules) {
  final id = rules.isEmpty || rng.nextInt(6) == 0
      ? 'missing'
      : rules[rng.nextInt(rules.length)].id;
  return RuleEdit(RuleOpKind.values[rng.nextInt(5)], id, rng.nextInt(5) - 1);
}
