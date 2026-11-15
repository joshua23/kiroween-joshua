import 'package:flutter/widgets.dart';

import '../domain/engine.dart';
import '../domain/models.dart';
import '../l10n/gen/app_localizations.dart';
import 'widgets/common.dart';

/// Facts that only ever hold 0 or 1 in a level are shown as yes/no.
Set<String> booleanFacts(LevelDef level) {
  final values = <String, Set<int>>{};
  void add(String f, int v) => (values[f] ??= {}).add(v);
  level.initialFacts.forEach(add);
  for (final r in level.initialRules) {
    add(r.when.fact, r.when.value);
    add(r.then.fact, r.then.value);
    for (final a in r.alternatives) {
      add(a.fact, a.value);
    }
    for (final e in r.effectOptions) {
      add(e.fact, e.value);
    }
  }
  add(level.goal.target.fact, level.goal.target.value);
  return {
    for (final e in values.entries)
      if (e.value.every((v) => v == 0 || v == 1)) e.key
  };
}

String cmpSymbol(Cmp c) => switch (c) { Cmp.gte => '≥', Cmp.lte => '≤', Cmp.eq => '=' };

class RuleText {
  RuleText(this.context, this.level) : bools = booleanFacts(level);
  final BuildContext context;
  final LevelDef level;
  final Set<String> bools;

  String fact(String f) => context.c('fact.$f');

  String value(String f, int v) {
    if (!bools.contains(f)) return '$v';
    final zh = context.lang == 'zh';
    return v >= 1 ? (zh ? '是' : 'yes') : (zh ? '否' : 'no');
  }

  String condition(Condition c) {
    if (bools.contains(c.fact) && c.cmp == Cmp.gte && c.value == 1) return fact(c.fact);
    if (bools.contains(c.fact) && c.cmp == Cmp.lte && c.value == 0) {
      return '${fact(c.fact)}: ${value(c.fact, 0)}';
    }
    return '${fact(c.fact)} ${cmpSymbol(c.cmp)} ${c.value}';
  }

  String effect(Effect e) => '${fact(e.fact)}: ${value(e.fact, e.value)}';

  String opLabel(RuleOpKind op) {
    final l = AppLocalizations.of(context);
    return switch (op) {
      RuleOpKind.toggle => l.opToggle,
      RuleOpKind.setThreshold => l.opSetThreshold,
      RuleOpKind.swapEffect => l.opSwapEffect,
      RuleOpKind.relaxCondition => l.opRelaxCondition,
      RuleOpKind.removeRule => l.opRemoveRule,
    };
  }

  String reject(RejectReason r) {
    final l = AppLocalizations.of(context);
    return switch (r) {
      RejectReason.opNotAllowed => l.rejectOpNotAllowed,
      RejectReason.ruleLocked => l.rejectRuleLocked,
      RejectReason.argOutOfRange => l.rejectArgOutOfRange,
      RejectReason.unknownRule => l.rejectUnknownRule,
      RejectReason.noAlternative => l.rejectNoAlternative,
    };
  }

  String editSummary(RuleEdit e, List<Rule> rules) {
    final title = context.c('rule.${e.ruleId}.title');
    final r = rules.where((x) => x.id == e.ruleId).firstOrNull;
    final detail = switch (e.op) {
      RuleOpKind.setThreshold => ': ${e.arg}',
      RuleOpKind.swapEffect when r != null && e.arg != null && e.arg! < r.effectOptions.length =>
        ': ${effect(r.effectOptions[e.arg!])}',
      _ => '',
    };
    return '${opLabel(e.op)} · $title$detail';
  }
}

/// Plain English summary of the board, sent to WARD as context only.
String ruleSummary(LevelDef level, List<Rule> rules, EvalResult r) {
  final b = StringBuffer('Goal: ${level.goal.target.fact} ${level.goal.target.cmp.name} ${level.goal.target.value}. ');
  b.write('Goal reached: ${r.goalReached}. Rules: ');
  for (final x in rules) {
    b.write('[${x.id}${x.enabled ? '' : ' OFF'}: if ${x.when.fact} ${x.when.cmp.name} ${x.when.value} '
        'then ${x.then.fact}=${x.then.value}] ');
  }
  b.write('Facts: ${r.facts}.');
  return b.toString();
}
