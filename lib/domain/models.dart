// Pure Dart domain models. No Flutter imports allowed in lib/domain/.

enum RuleCategory { cultural, educational, legal }

enum RuleOpKind { toggle, setThreshold, swapEffect, relaxCondition, removeRule }

enum LevelTheme { creation, speech, movement, combined }

enum Cmp { gte, lte, eq }

T _enumByName<T extends Enum>(List<T> values, String name) =>
    values.firstWhere((v) => v.name == name,
        orElse: () => throw FormatException('Unknown value "$name"'));

class Condition {
  const Condition(this.fact, this.cmp, this.value);
  final String fact;
  final Cmp cmp;
  final int value;

  bool holds(Map<String, int> facts) {
    final v = facts[fact] ?? 0;
    switch (cmp) {
      case Cmp.gte:
        return v >= value;
      case Cmp.lte:
        return v <= value;
      case Cmp.eq:
        return v == value;
    }
  }

  Condition withValue(int v) => Condition(fact, cmp, v);

  factory Condition.fromJson(Map<String, dynamic> j) => Condition(
      j['fact'] as String, _enumByName(Cmp.values, j['cmp'] as String),
      j['value'] as int);

  String get key => '$fact${cmp.name}$value';

  @override
  bool operator ==(Object other) =>
      other is Condition &&
      other.fact == fact &&
      other.cmp == cmp &&
      other.value == value;

  @override
  int get hashCode => Object.hash(fact, cmp, value);

  @override
  String toString() => 'Condition($key)';
}

class Effect {
  const Effect(this.fact, this.value);
  final String fact;
  final int value;

  factory Effect.fromJson(Map<String, dynamic> j) =>
      Effect(j['fact'] as String, j['value'] as int);

  @override
  bool operator ==(Object other) =>
      other is Effect && other.fact == fact && other.value == value;

  @override
  int get hashCode => Object.hash(fact, value);

  @override
  String toString() => 'Effect($fact=$value)';
}

class Rule {
  const Rule({
    required this.id,
    required this.category,
    required this.when,
    required this.then,
    this.enabled = true,
    this.alternatives = const [],
    this.effectOptions = const [],
    this.ops,
  });

  /// Stable id, used for text lookup (`rule.<id>.title`).
  final String id;
  final RuleCategory category;
  final Condition when;
  final Effect then;
  final bool enabled;

  /// Remaining conditions that `relaxCondition` can switch to, in order.
  final List<Condition> alternatives;

  /// Declared effects that `swapEffect` can pick by index.
  final List<Effect> effectOptions;

  /// Optional per-rule restriction of the level's allowed ops.
  /// `null` means every op the level allows.
  final Set<RuleOpKind>? ops;

  Rule copyWith({
    Condition? when,
    Effect? then,
    bool? enabled,
    List<Condition>? alternatives,
  }) =>
      Rule(
        id: id,
        category: category,
        when: when ?? this.when,
        then: then ?? this.then,
        enabled: enabled ?? this.enabled,
        alternatives: alternatives ?? this.alternatives,
        effectOptions: effectOptions,
        ops: ops,
      );

  factory Rule.fromJson(Map<String, dynamic> j) => Rule(
        id: j['id'] as String,
        category: _enumByName(RuleCategory.values, j['category'] as String),
        when: Condition.fromJson(j['when'] as Map<String, dynamic>),
        then: Effect.fromJson(j['then'] as Map<String, dynamic>),
        enabled: (j['enabled'] as bool?) ?? true,
        alternatives: [
          for (final a in (j['alternatives'] as List? ?? const []))
            Condition.fromJson(a as Map<String, dynamic>)
        ],
        effectOptions: [
          for (final e in (j['effectOptions'] as List? ?? const []))
            Effect.fromJson(e as Map<String, dynamic>)
        ],
        ops: j['ops'] == null
            ? null
            : {
                for (final o in j['ops'] as List)
                  _enumByName(RuleOpKind.values, o as String)
              },
      );

  /// Canonical state key used by the solver's visited set.
  String get key =>
      '$id:${enabled ? 1 : 0}:${when.key}:${then.fact}=${then.value}:${alternatives.length}';

  @override
  bool operator ==(Object other) => other is Rule && other.key == key;

  @override
  int get hashCode => key.hashCode;

  @override
  String toString() => 'Rule($key)';
}

class RuleEdit {
  const RuleEdit(this.op, this.ruleId, [this.arg]);
  final RuleOpKind op;
  final String ruleId;
  final int? arg;

  Map<String, dynamic> toJson() =>
      {'op': op.name, 'ruleId': ruleId, if (arg != null) 'arg': arg};

  @override
  bool operator ==(Object other) =>
      other is RuleEdit &&
      other.op == op &&
      other.ruleId == ruleId &&
      other.arg == arg;

  @override
  int get hashCode => Object.hash(op, ruleId, arg);

  @override
  String toString() => 'RuleEdit(${op.name} $ruleId${arg == null ? '' : ' $arg'})';
}

class Goal {
  const Goal(this.target);
  final Condition target;
}

class LevelDef {
  const LevelDef({
    required this.number,
    required this.theme,
    required this.zoneId,
    required this.initialFacts,
    required this.initialRules,
    required this.goal,
    required this.allowedOps,
    this.lockedRuleIds = const {},
    required this.maxEdits,
    this.thresholdCandidates = const [],
  });

  final int number;
  final LevelTheme theme;
  final String zoneId;
  final Map<String, int> initialFacts;
  final List<Rule> initialRules;
  final Goal goal;
  final Set<RuleOpKind> allowedOps;
  final Set<String> lockedRuleIds;
  final int maxEdits;
  final List<int> thresholdCandidates;

  /// Ops actually usable on [rule]: level ops, narrowed by the rule's own list.
  Set<RuleOpKind> opsFor(Rule rule) {
    if (lockedRuleIds.contains(rule.id)) return const {};
    final r = rule.ops;
    return r == null ? allowedOps : allowedOps.intersection(r);
  }

  factory LevelDef.fromJson(Map<String, dynamic> j) {
    final rules = [
      for (final r in j['rules'] as List) Rule.fromJson(r as Map<String, dynamic>)
    ];
    final ids = <String>{};
    for (final r in rules) {
      if (!ids.add(r.id)) throw FormatException('Duplicate rule id ${r.id}');
    }
    final locked = {for (final id in j['lockedRuleIds'] as List? ?? const []) id as String};
    for (final id in locked) {
      if (!ids.contains(id)) throw FormatException('Locked id $id is not a rule');
    }
    final number = j['number'] as int;
    if (number < 1 || number > 7) throw FormatException('Level number $number');
    final maxEdits = j['maxEdits'] as int;
    if (maxEdits < 1) throw const FormatException('maxEdits must be >= 1');
    return LevelDef(
      number: number,
      theme: _enumByName(LevelTheme.values, j['theme'] as String),
      zoneId: j['zoneId'] as String,
      initialFacts: {
        for (final e in (j['initialFacts'] as Map<String, dynamic>).entries)
          e.key: e.value as int
      },
      initialRules: rules,
      goal: Goal(Condition.fromJson(j['goal'] as Map<String, dynamic>)),
      allowedOps: {
        for (final o in j['allowedOps'] as List)
          _enumByName(RuleOpKind.values, o as String)
      },
      lockedRuleIds: locked,
      maxEdits: maxEdits,
      thresholdCandidates: [
        for (final v in j['thresholdCandidates'] as List? ?? const []) v as int
      ],
    );
  }
}
