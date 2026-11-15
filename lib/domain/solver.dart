import 'dart:collection';

import 'engine.dart';
import 'models.dart';

class SolveResult {
  const SolveResult(this.solvable, this.path);
  final bool solvable;
  final List<RuleEdit> path;
}

String _stateKey(List<Rule> rules) => rules.map((r) => r.key).join('|');

/// Breadth-first search over rule lists, bounded by `level.maxEdits`.
/// Uses the same [evaluate] and [applyEdit] as the game, and returns a
/// shortest edit path.
SolveResult solve(LevelDef level, {List<Rule>? from}) {
  final start = from ?? level.initialRules;
  if (evaluate(level, start).goalReached) return const SolveResult(true, []);

  final queue = Queue<(List<Rule>, List<RuleEdit>)>()..add((start, const []));
  final visited = <String>{_stateKey(start)};

  while (queue.isNotEmpty) {
    final (rules, path) = queue.removeFirst();
    if (path.length >= level.maxEdits) continue;
    for (final e in candidateEdits(level, rules)) {
      final r = applyEdit(level, rules, e);
      if (r is! Applied) continue;
      final key = _stateKey(r.rules);
      if (!visited.add(key)) continue;
      final nextPath = [...path, e];
      if (evaluate(level, r.rules).goalReached) {
        return SolveResult(true, nextPath);
      }
      queue.add((r.rules, nextPath));
    }
  }
  return const SolveResult(false, []);
}
