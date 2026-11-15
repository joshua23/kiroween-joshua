// Pure progress rules: unlocking, stage advance, spirit gear, sync merge.

const levelCount = 7;
const maxStage = 7;

/// Spirit Gear granted on reaching each Stage. Index 0 is Stage 1.
/// The hero painter and the inventory both read this list.
const gearByStage = <String>[
  'spark_pencil', // 1
  'makers_glove', // 2
  'voice_charm', // 3
  'echo_badge', // 4
  'wind_boots', // 5
  'gate_key', // 6
  'crown_of_rules', // 7
];

List<String> gearForStage(int stage) =>
    gearByStage.sublist(0, stage.clamp(0, maxStage));

class Progress {
  const Progress({this.completed = const {}, this.stage = 0});
  final Set<int> completed;
  final int stage;

  static const empty = Progress();

  bool isUnlocked(int level) =>
      level == 1 || (level >= 2 && level <= levelCount && completed.contains(level - 1));

  bool isCompleted(int level) => completed.contains(level);

  /// Records a completion. Stage rises only on the first completion of a level.
  Progress complete(int level) {
    if (completed.contains(level)) return this;
    final next = {...completed, level};
    return Progress(completed: next, stage: (stage + 1).clamp(0, maxStage));
  }

  /// Set union of completions, max stage clamped to 7. Idempotent and monotone.
  Progress merge(Progress other) {
    final union = {...completed, ...other.completed};
    final s = [stage, other.stage, union.length]
        .reduce((a, b) => a > b ? a : b)
        .clamp(0, maxStage);
    return Progress(completed: union, stage: s);
  }

  Map<String, dynamic> toJson() =>
      {'completed': (completed.toList()..sort()), 'stage': stage};

  factory Progress.fromJson(Map<String, dynamic> j) {
    final levels = {
      for (final v in j['completed'] as List)
        if (v is int && v >= 1 && v <= levelCount) v
    };
    final stage = (j['stage'] as int).clamp(0, maxStage);
    return Progress(completed: levels, stage: stage);
  }

  @override
  bool operator ==(Object other) =>
      other is Progress &&
      other.stage == stage &&
      other.completed.length == completed.length &&
      other.completed.containsAll(completed);

  @override
  int get hashCode => Object.hash(stage, completed.length);
}
