import 'engine.dart';
import 'models.dart';

/// Immutable play state for one level, with an undo history.
class LevelSession {
  LevelSession._(this.level, this.rules, this.history, this.result,
      this.lastReject, this.editCount);

  factory LevelSession.start(LevelDef level) {
    final rules = List<Rule>.unmodifiable(level.initialRules);
    return LevelSession._(level, rules, const [], evaluate(level, rules), null, 0);
  }

  final LevelDef level;
  final List<Rule> rules;
  final List<List<Rule>> history;
  final EvalResult result;
  final RejectReason? lastReject;

  /// Number of successful edits made so far (undo does not decrease it).
  final int editCount;

  bool get completed => result.goalReached;
  bool get canUndo => history.isNotEmpty;

  LevelSession apply(RuleEdit e) {
    final r = applyEdit(level, rules, e);
    switch (r) {
      case Rejected(:final reason):
        return LevelSession._(level, rules, history, result, reason, editCount);
      case Applied(rules: final next):
        final frozen = List<Rule>.unmodifiable(next);
        return LevelSession._(level, frozen, [...history, rules],
            evaluate(level, frozen), null, editCount + 1);
    }
  }

  LevelSession undo() {
    if (history.isEmpty) return this;
    final prev = history.last;
    return LevelSession._(level, prev, history.sublist(0, history.length - 1),
        evaluate(level, prev), null, editCount);
  }

  LevelSession reset() => LevelSession.start(level);
}
