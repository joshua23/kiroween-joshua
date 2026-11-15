import 'models.dart';

/// Two rules fired in the same pass and wrote different values to one fact.
class Contradiction {
  const Contradiction(this.fact, this.ruleIdA, this.ruleIdB);
  final String fact;
  final String ruleIdA;
  final String ruleIdB;

  @override
  bool operator ==(Object other) =>
      other is Contradiction &&
      other.fact == fact &&
      other.ruleIdA == ruleIdA &&
      other.ruleIdB == ruleIdB;

  @override
  int get hashCode => Object.hash(fact, ruleIdA, ruleIdB);
}

class EvalResult {
  const EvalResult({
    required this.facts,
    required this.goalReached,
    required this.firedRuleIds,
    required this.contradictions,
  });
  final Map<String, int> facts;
  final bool goalReached;

  /// Rules that fired in the final pass (the stable state), in list order.
  final List<String> firedRuleIds;
  final List<Contradiction> contradictions;

  @override
  bool operator ==(Object other) {
    if (other is! EvalResult || other.goalReached != goalReached) return false;
    if (other.facts.length != facts.length) return false;
    for (final e in facts.entries) {
      if (other.facts[e.key] != e.value) return false;
    }
    return _listEq(other.firedRuleIds, firedRuleIds) &&
        _listEq(other.contradictions, contradictions);
  }

  @override
  int get hashCode => Object.hash(goalReached, firedRuleIds.length, facts.length);
}

bool _listEq<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Pure, deterministic evaluation.
///
/// Each pass checks every enabled rule against a snapshot of the facts taken
/// at the start of the pass, then applies effects in list order, so a later
/// rule wins a write conflict. Passes stop at a fixpoint or after
/// `rules.length + 1` passes, which guarantees termination.
EvalResult evaluate(LevelDef level, List<Rule> rules) {
  final facts = Map<String, int>.of(level.initialFacts);
  final contradictions = <Contradiction>[];
  final seen = <Contradiction>{};
  var fired = <String>[];
  final maxPasses = rules.length + 1;

  for (var pass = 0; pass < maxPasses; pass++) {
    final snapshot = Map<String, int>.of(facts);
    final writers = <String, String>{}; // fact -> rule id of last writer
    final written = <String, int>{};
    fired = <String>[];
    for (final rule in rules) {
      if (!rule.enabled || !rule.when.holds(snapshot)) continue;
      fired.add(rule.id);
      final f = rule.then.fact;
      final prev = writers[f];
      if (prev != null && written[f] != rule.then.value) {
        final c = Contradiction(f, prev, rule.id);
        if (seen.add(c)) contradictions.add(c);
      }
      writers[f] = rule.id;
      written[f] = rule.then.value;
    }
    var changed = false;
    written.forEach((f, v) {
      if (facts[f] != v) {
        facts[f] = v;
        changed = true;
      }
    });
    if (!changed) break;
  }

  return EvalResult(
    facts: facts,
    goalReached: level.goal.target.holds(facts),
    firedRuleIds: fired,
    contradictions: contradictions,
  );
}

enum RejectReason { opNotAllowed, ruleLocked, argOutOfRange, unknownRule, noAlternative }

sealed class EditResult {
  const EditResult();
}

class Applied extends EditResult {
  const Applied(this.rules);
  final List<Rule> rules;
}

class Rejected extends EditResult {
  const Rejected(this.reason);
  final RejectReason reason;
}

const thresholdMin = 0;
const thresholdMax = 100;

/// Applies one rewrite. Never mutates [rules]; a rejection leaves the caller's
/// list as it was.
EditResult applyEdit(LevelDef level, List<Rule> rules, RuleEdit e) {
  final i = rules.indexWhere((r) => r.id == e.ruleId);
  if (i < 0) return const Rejected(RejectReason.unknownRule);
  final rule = rules[i];
  if (level.lockedRuleIds.contains(rule.id)) {
    return const Rejected(RejectReason.ruleLocked);
  }
  if (!level.opsFor(rule).contains(e.op)) {
    return const Rejected(RejectReason.opNotAllowed);
  }

  final next = List<Rule>.of(rules);
  switch (e.op) {
    case RuleOpKind.toggle:
      next[i] = rule.copyWith(enabled: !rule.enabled);
    case RuleOpKind.setThreshold:
      final a = e.arg;
      if (a == null || a < thresholdMin || a > thresholdMax) {
        return const Rejected(RejectReason.argOutOfRange);
      }
      next[i] = rule.copyWith(when: rule.when.withValue(a));
    case RuleOpKind.swapEffect:
      final a = e.arg;
      if (a == null || a < 0 || a >= rule.effectOptions.length) {
        return const Rejected(RejectReason.argOutOfRange);
      }
      next[i] = rule.copyWith(then: rule.effectOptions[a]);
    case RuleOpKind.relaxCondition:
      if (rule.alternatives.isEmpty) {
        return const Rejected(RejectReason.noAlternative);
      }
      next[i] = rule.copyWith(
          when: rule.alternatives.first,
          alternatives: rule.alternatives.sublist(1));
    case RuleOpKind.removeRule:
      next.removeAt(i);
  }
  return Applied(next);
}

/// Every edit the player could make from [rules], used by the solver and hints.
List<RuleEdit> candidateEdits(LevelDef level, List<Rule> rules) {
  final out = <RuleEdit>[];
  for (final r in rules) {
    for (final op in RuleOpKind.values) {
      if (!level.opsFor(r).contains(op)) continue;
      switch (op) {
        case RuleOpKind.setThreshold:
          for (final v in level.thresholdCandidates) {
            if (v != r.when.value) out.add(RuleEdit(op, r.id, v));
          }
        case RuleOpKind.swapEffect:
          for (var k = 0; k < r.effectOptions.length; k++) {
            if (r.effectOptions[k] != r.then) out.add(RuleEdit(op, r.id, k));
          }
        case RuleOpKind.relaxCondition:
          if (r.alternatives.isNotEmpty) out.add(RuleEdit(op, r.id));
        case RuleOpKind.toggle:
        case RuleOpKind.removeRule:
          out.add(RuleEdit(op, r.id));
      }
    }
  }
  return out;
}
