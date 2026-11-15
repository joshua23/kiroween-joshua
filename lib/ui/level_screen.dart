import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../art/comic.dart';
import '../art/palette.dart';
import '../art/zone_painter.dart';
import '../data/ward_service.dart';
import '../domain/models.dart';
import '../domain/progress.dart';
import '../domain/session.dart';
import '../domain/solver.dart';
import '../state/providers.dart';
import 'map_screen.dart';
import 'rule_text.dart';
import 'widgets/common.dart';

class LevelScreen extends ConsumerWidget {
  const LevelScreen({super.key, required this.number});
  final int number;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final def = ref.watch(levelDefProvider(number));
    return def.when(
      data: (level) => LevelPlay(key: ValueKey('level$number'), level: level),
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('Level $number failed to load: $e'))),
    );
  }
}

class LevelPlay extends ConsumerStatefulWidget {
  const LevelPlay({super.key, required this.level});
  final LevelDef level;

  @override
  ConsumerState<LevelPlay> createState() => LevelPlayState();
}

class LevelPlayState extends ConsumerState<LevelPlay> {
  late LevelSession session = LevelSession.start(widget.level);
  String? selectedId;
  String? wardLine;
  bool wardThinking = false;
  bool wardCalm = false;
  String? message;
  RuleEdit? hint;
  bool showWin = false;
  bool firstWin = false;
  int _wardRequest = 0;
  final _talk = TextEditingController();

  LevelDef get level => widget.level;

  @override
  void initState() {
    super.initState();
    final first = level.initialRules.where((r) => level.opsFor(r).isNotEmpty).firstOrNull;
    selectedId = first?.id ?? level.initialRules.firstOrNull?.id;
  }

  @override
  void dispose() {
    _talk.dispose();
    super.dispose();
  }

  String get _lang => ref.read(localeProvider).languageCode;

  Future<void> _ward(WardEvent event, {String playerText = ''}) async {
    final id = ++_wardRequest;
    setState(() => wardThinking = true);
    final ward = ref.read(wardServiceProvider);
    final line = await ward.say(
      level: level.number,
      locale: _lang,
      event: event,
      editCount: session.editCount,
      playerText: playerText,
      ruleSummary: ruleSummary(level, session.rules, session.result),
    );
    if (!mounted || id != _wardRequest) return;
    setState(() {
      wardLine = line.text;
      wardThinking = false;
    });
    ref.read(repositoryProvider).logTurn(level.number, line.text, line.fallback);
  }

  /// Applies one edit. Public so tests can drive the screen with solver paths.
  void applyEdit(RuleEdit e) {
    final wasDone = session.completed;
    final next = session.apply(e);
    final rt = RuleText(context, level);
    setState(() {
      hint = null;
      session = next;
      message = next.lastReject == null ? null : rt.reject(next.lastReject!);
      if (!session.rules.any((r) => r.id == selectedId)) selectedId = null;
    });
    if (next.lastReject != null) {
      _ward(WardEvent.fail, playerText: rt.editSummary(e, session.rules));
      return;
    }
    ref.read(repositoryProvider).logEdit(level.number, e);
    if (next.completed && !wasDone) {
      final first = ref.read(progressProvider.notifier).complete(level.number);
      setState(() {
        showWin = true;
        firstWin = first;
        wardCalm = true;
      });
      _ward(WardEvent.goal, playerText: rt.editSummary(e, session.rules));
    } else {
      _ward(WardEvent.edit, playerText: rt.editSummary(e, session.rules));
    }
  }

  void _undo() => setState(() {
        session = session.undo();
        message = null;
        hint = null;
      });

  void _reset() => setState(() {
        session = session.reset();
        message = null;
        hint = null;
        showWin = false;
        wardCalm = false;
      });

  void _hint() {
    final s = solve(level, from: session.rules);
    setState(() {
      if (!s.solvable || s.path.isEmpty) {
        hint = null;
        message = context.l.hintNone;
      } else {
        hint = s.path.first;
        selectedId = hint!.ruleId;
        message = '${context.l.hint}: ${RuleText(context, level).editSummary(hint!, session.rules)}';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(progressProvider);
    ref.watch(localeProvider);
    final rt = RuleText(context, level);
    final l = context.l;
    final zone = level.zoneId;
    final ward = WardBalloon(
      text: wardLine ?? context.c('ward.l${level.number}.intro'),
      thinking: wardThinking,
      calm: wardCalm,
    );

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Palette.deepNavy,
        leading: IconButton(tooltip: l.back, icon: const Icon(Icons.map), onPressed: () => context.go('/map')),
        title: Text('${l.level(level.number)} · ${context.c('zone.$zone.name')}',
            style: Palette.title(22), overflow: TextOverflow.ellipsis),
        actions: const [Padding(padding: EdgeInsets.all(8), child: LocaleSwitch())],
      ),
      body: Stack(children: [
        LayoutBuilder(builder: (context, c) {
          final wide = c.maxWidth >= 1000;
          final scene = _Scene(level: level, stage: progress.stage, freed: session.completed);
          final rules = _RuleList(
            level: level,
            session: session,
            rt: rt,
            selectedId: selectedId,
            hintId: hint?.ruleId,
            onSelect: (id) => setState(() => selectedId = id),
          );
          final detail = _DetailPanel(
            level: level,
            session: session,
            rt: rt,
            rule: session.rules.where((r) => r.id == selectedId).firstOrNull,
            hint: hint,
            message: message,
            onEdit: applyEdit,
          );
          final status = _StatusPanel(level: level, session: session, rt: rt);
          final controls = Wrap(spacing: 8, runSpacing: 8, children: [
            OutlinedButton.icon(
                onPressed: session.canUndo ? _undo : null, icon: const Icon(Icons.undo), label: Text(l.undo)),
            OutlinedButton.icon(onPressed: _reset, icon: const Icon(Icons.refresh), label: Text(l.reset)),
            OutlinedButton.icon(
                onPressed: session.completed ? null : _hint,
                icon: const Icon(Icons.lightbulb_outline),
                label: Text(l.hint)),
          ]);
          final talk = _TalkBox(
            controller: _talk,
            onSend: (t) {
              if (t.trim().isEmpty) return;
              _talk.clear();
              _ward(WardEvent.talk, playerText: t.trim());
            },
          );

          if (wide) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(
                  width: 300,
                  child: SingleChildScrollView(
                    child: Column(children: [scene, const SizedBox(height: 12), status]),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      ward,
                      const SizedBox(height: 8),
                      talk,
                      const SizedBox(height: 12),
                      rules,
                    ]),
                  ),
                ),
                const SizedBox(width: 16),
                SizedBox(
                  width: 340,
                  child: SingleChildScrollView(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [detail, const SizedBox(height: 12), controls]),
                  ),
                ),
              ]),
            );
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              scene,
              const SizedBox(height: 10),
              ward,
              const SizedBox(height: 8),
              talk,
              const SizedBox(height: 10),
              status,
              const SizedBox(height: 10),
              rules,
              const SizedBox(height: 10),
              detail,
              const SizedBox(height: 10),
              controls,
            ]),
          );
        }),
        if (showWin)
          _WinOverlay(
            level: level,
            stage: progress.stage,
            newGear: firstWin,
            wardLine: wardLine,
            onClose: () => setState(() => showWin = false),
          ),
      ]),
    );
  }
}

class _Scene extends StatelessWidget {
  const _Scene({required this.level, required this.stage, required this.freed});
  final LevelDef level;
  final int stage;
  final bool freed;

  @override
  Widget build(BuildContext context) {
    return ComicPanel(
      accent: Palette.theme(level.theme),
      padding: const EdgeInsets.all(8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          height: 180,
          child: Stack(fit: StackFit.expand, children: [
            CustomPaint(painter: ZonePainter(level.zoneId, freed: freed)),
            Align(alignment: const Alignment(-0.55, 0.9), child: HeroFigure(stage: stage, size: 120)),
          ]),
        ),
        const SizedBox(height: 8),
        Text(themeLabel(context, level.theme),
            style: TextStyle(color: Palette.theme(level.theme), fontWeight: FontWeight.w900, letterSpacing: 1)),
        Text(context.c('zone.${level.zoneId}.blurb'), style: const TextStyle(fontSize: 13, height: 1.35)),
      ]),
    );
  }
}

class _RuleList extends StatelessWidget {
  const _RuleList({
    required this.level,
    required this.session,
    required this.rt,
    required this.selectedId,
    required this.hintId,
    required this.onSelect,
  });
  final LevelDef level;
  final LevelSession session;
  final RuleText rt;
  final String? selectedId;
  final String? hintId;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final conflicts = <String>{
      for (final c in session.result.contradictions) ...[c.ruleIdA, c.ruleIdB]
    };
    final fired = session.result.firedRuleIds.toSet();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(context.l.rules, style: Palette.title(24)),
      const SizedBox(height: 4),
      Text(context.l.selectRule, style: const TextStyle(color: Palette.ashGrey, fontSize: 13)),
      const SizedBox(height: 8),
      for (final r in session.rules)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _RuleCard(
            rule: r,
            rt: rt,
            locked: level.lockedRuleIds.contains(r.id),
            selected: r.id == selectedId,
            hinted: r.id == hintId,
            conflict: conflicts.contains(r.id),
            fired: fired.contains(r.id),
            onTap: () => onSelect(r.id),
          ),
        ),
    ]);
  }
}

class _RuleCard extends StatelessWidget {
  const _RuleCard({
    required this.rule,
    required this.rt,
    required this.locked,
    required this.selected,
    required this.hinted,
    required this.conflict,
    required this.fired,
    required this.onTap,
  });
  final Rule rule;
  final RuleText rt;
  final bool locked, selected, hinted, conflict, fired;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final cat = switch (rule.category) {
      RuleCategory.cultural => l.catCultural,
      RuleCategory.educational => l.catEducational,
      RuleCategory.legal => l.catLegal,
    };
    final title = context.c('rule.${rule.id}.title');
    final tags = [
      cat,
      if (locked) l.ruleLockedTag,
      if (!rule.enabled) l.ruleOff,
      if (conflict) l.conflict,
    ];
    return Semantics(
      button: true,
      selected: selected,
      label: '$title. ${tags.join(', ')}. ${l.ruleIf} ${rt.condition(rule.when)} ${l.ruleThen} ${rt.effect(rule.then)}',
      child: InkWell(
        key: ValueKey('card-${rule.id}'),
        onTap: onTap,
        child: ExcludeSemantics(
          child: ComicPanel(
            accent: Palette.category(rule.category),
            selected: selected,
            hinted: hinted,
            conflict: conflict,
            disabled: !rule.enabled,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                if (locked) const Padding(padding: EdgeInsets.only(right: 6), child: Icon(Icons.lock, size: 16, color: Palette.signalRed)),
                Expanded(
                  child: Text(title,
                      style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: rule.enabled ? Palette.paper : Palette.ashGrey,
                          decoration: rule.enabled ? null : TextDecoration.lineThrough)),
                ),
                if (conflict) const SizedBox(width: 30),
              ]),
              const SizedBox(height: 4),
              Wrap(spacing: 6, children: [
                for (final t in tags)
                  Text(t.toUpperCase(),
                      style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 1,
                          fontWeight: FontWeight.w900,
                          color: t == l.conflict || t == l.ruleLockedTag ? Palette.signalRed : Palette.category(rule.category))),
              ]),
              const SizedBox(height: 6),
              Text(context.c('rule.${rule.id}.flavor'),
                  style: const TextStyle(fontSize: 13, fontStyle: FontStyle.italic, color: Palette.cyanGlow, height: 1.3)),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                color: Palette.deepNavy,
                child: Text.rich(TextSpan(children: [
                  TextSpan(text: '${l.ruleIf} ', style: const TextStyle(color: Palette.gold, fontWeight: FontWeight.w900)),
                  TextSpan(text: rt.condition(rule.when)),
                  TextSpan(text: '  ${l.ruleThen} ', style: const TextStyle(color: Palette.gold, fontWeight: FontWeight.w900)),
                  TextSpan(text: rt.effect(rule.then)),
                  if (fired && rule.enabled)
                    const WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: Padding(
                        padding: EdgeInsets.only(left: 6),
                        child: Icon(Icons.bolt, size: 18, color: Palette.gold),
                      ),
                    ),
                ]), style: const TextStyle(fontSize: 14, fontFamilyFallback: Palette.bodyFonts)),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _DetailPanel extends StatelessWidget {
  const _DetailPanel({
    required this.level,
    required this.session,
    required this.rt,
    required this.rule,
    required this.hint,
    required this.message,
    required this.onEdit,
  });
  final LevelDef level;
  final LevelSession session;
  final RuleText rt;
  final Rule? rule;
  final RuleEdit? hint;
  final String? message;
  final ValueChanged<RuleEdit> onEdit;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final r = rule;
    final done = session.completed;
    final children = <Widget>[
      Text(l.available, style: Palette.title(20)),
      const SizedBox(height: 8),
    ];
    if (r == null) {
      children.add(Text(l.selectRule));
    } else {
      children.add(Text(context.c('rule.${r.id}.title'), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)));
      children.add(const SizedBox(height: 8));
      final usable = level.opsFor(r);
      for (final op in RuleOpKind.values.where(level.allowedOps.contains)) {
        children.add(_OpRow(
          op: op,
          rule: r,
          level: level,
          rt: rt,
          usable: usable.contains(op),
          hint: hint,
          enabled: !done,
          onEdit: onEdit,
        ));
      }
    }
    if (message != null) {
      children.addAll([
        const SizedBox(height: 10),
        Container(
          key: const ValueKey('message'),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: (hint != null ? Palette.mint : Palette.signalRed).withValues(alpha: 0.2),
            border: Border.all(color: hint != null ? Palette.mint : Palette.signalRed, width: 2),
          ),
          child: Semantics(liveRegion: true, child: Text(message!, style: const TextStyle(fontWeight: FontWeight.w700))),
        ),
      ]);
    }
    children.addAll([
      const SizedBox(height: 8),
      Text(l.editsUsed(session.editCount), style: const TextStyle(color: Palette.ashGrey, fontSize: 12)),
    ]);
    return ComicPanel(
      accent: Palette.electricBlue,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    );
  }
}

class _OpRow extends StatelessWidget {
  const _OpRow({
    required this.op,
    required this.rule,
    required this.level,
    required this.rt,
    required this.usable,
    required this.hint,
    required this.enabled,
    required this.onEdit,
  });
  final RuleOpKind op;
  final Rule rule;
  final LevelDef level;
  final RuleText rt;
  final bool usable;
  final RuleEdit? hint;
  final bool enabled;
  final ValueChanged<RuleEdit> onEdit;

  Widget _btn(BuildContext context, String label, RuleEdit e) {
    final hinted = hint == e;
    final style = usable
        ? ElevatedButton.styleFrom(
            backgroundColor: hinted ? Palette.mint : Palette.gold,
            foregroundColor: Palette.ink,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          )
        : ElevatedButton.styleFrom(
            backgroundColor: Palette.navyLight,
            foregroundColor: Palette.ashGrey,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          );
    return ElevatedButton(
      key: ValueKey('op-${e.op.name}-${e.ruleId}-${e.arg}'),
      style: style,
      onPressed: enabled ? () => onEdit(e) : null,
      child: Text(label, textAlign: TextAlign.center),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final List<Widget> buttons;
    switch (op) {
      case RuleOpKind.toggle:
        buttons = [_btn(context, rule.enabled ? '${l.opToggle}: OFF' : '${l.opToggle}: ON', RuleEdit(op, rule.id))];
      case RuleOpKind.setThreshold:
        final values = level.thresholdCandidates.where((v) => v != rule.when.value).toList();
        buttons = [
          for (final v in values.isEmpty ? [0] : values)
            _btn(context, '${rt.fact(rule.when.fact)} ${cmpSymbol(rule.when.cmp)} $v', RuleEdit(op, rule.id, v)),
        ];
      case RuleOpKind.swapEffect:
        final opts = [
          for (var k = 0; k < rule.effectOptions.length; k++)
            if (rule.effectOptions[k] != rule.then) k
        ];
        buttons = opts.isEmpty
            ? [_btn(context, l.opSwapEffect, RuleEdit(op, rule.id, 0))]
            : [for (final k in opts) _btn(context, rt.effect(rule.effectOptions[k]), RuleEdit(op, rule.id, k))];
      case RuleOpKind.relaxCondition:
        buttons = [
          _btn(
              context,
              rule.alternatives.isEmpty ? l.opRelaxCondition : '${l.ruleIf} ${rt.condition(rule.alternatives.first)}',
              RuleEdit(op, rule.id)),
        ];
      case RuleOpKind.removeRule:
        buttons = [_btn(context, l.opRemoveRule, RuleEdit(op, rule.id))];
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(rt.opLabel(op).toUpperCase(),
            style: TextStyle(
                fontSize: 11,
                letterSpacing: 1,
                fontWeight: FontWeight.w900,
                color: usable ? Palette.cyanGlow : Palette.ashGrey)),
        const SizedBox(height: 4),
        Wrap(spacing: 6, runSpacing: 6, children: buttons),
      ]),
    );
  }
}

class _StatusPanel extends StatelessWidget {
  const _StatusPanel({required this.level, required this.session, required this.rt});
  final LevelDef level;
  final LevelSession session;
  final RuleText rt;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final done = session.completed;
    final facts = session.result.facts;
    final goalFact = level.goal.target.fact;
    return ComicPanel(
      accent: done ? Palette.mint : Palette.signalRed,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(l.goal, style: Palette.title(18)),
        Text(context.c('goal.${level.number}'), style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Semantics(
          liveRegion: true,
          child: Container(
            key: const ValueKey('goal-status'),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            color: done ? Palette.mint : Palette.signalRed,
            child: Text(done ? l.goalReached : l.goalBlocked,
                style: const TextStyle(color: Palette.ink, fontWeight: FontWeight.w900)),
          ),
        ),
        const SizedBox(height: 10),
        Text(l.facts, style: const TextStyle(fontWeight: FontWeight.w900, color: Palette.cyanGlow)),
        const SizedBox(height: 4),
        for (final f in level.initialFacts.keys)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 1),
            child: Row(children: [
              Expanded(
                child: Text(rt.fact(f),
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: f == goalFact ? FontWeight.w900 : FontWeight.w400,
                        color: f == goalFact ? Palette.gold : Palette.paper)),
              ),
              Text(rt.value(f, facts[f] ?? 0), style: const TextStyle(fontWeight: FontWeight.w900)),
            ]),
          ),
      ]),
    );
  }
}

class _TalkBox extends StatelessWidget {
  const _TalkBox({required this.controller, required this.onSend});
  final TextEditingController controller;
  final ValueChanged<String> onSend;

  @override
  Widget build(BuildContext context) {
    final zh = context.lang == 'zh';
    return Row(children: [
      Expanded(
        child: TextField(
          controller: controller,
          maxLength: 200,
          onSubmitted: onSend,
          decoration: InputDecoration(
            counterText: '',
            isDense: true,
            filled: true,
            fillColor: Palette.navy,
            hintText: zh ? '回应 WARD……' : 'Answer WARD…',
            border: const OutlineInputBorder(borderSide: BorderSide(color: Palette.ink, width: 2)),
          ),
        ),
      ),
      const SizedBox(width: 6),
      IconButton.filled(
        tooltip: zh ? '发送' : 'Send',
        onPressed: () => onSend(controller.text),
        icon: const Icon(Icons.send),
      ),
    ]);
  }
}

class _WinOverlay extends StatelessWidget {
  const _WinOverlay({
    required this.level,
    required this.stage,
    required this.newGear,
    required this.wardLine,
    required this.onClose,
  });
  final LevelDef level;
  final int stage;
  final bool newGear;
  final String? wardLine;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final last = level.number == levelCount;
    final gear = gearForStage(stage);
    return Positioned.fill(
      child: Container(
        color: Palette.deepNavy.withValues(alpha: 0.88),
        child: Stack(children: [
          Positioned.fill(child: CustomPaint(painter: SpeedLinesPainter(color: Palette.gold, center: const Offset(0.5, 0.4)))),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: ComicPanel(
                  accent: Palette.gold,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(l.levelFreed, key: const ValueKey('freed'), style: Palette.title(44), textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    HeroFigure(stage: stage, size: 200),
                    Text(l.stage(stage), style: Palette.title(22, color: Palette.cyanGlow)),
                    if (newGear && gear.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text('+ ${context.c('gear.${gear.last}')}',
                          style: Palette.title(24, color: Palette.paper)),
                    ],
                    const SizedBox(height: 10),
                    WardBalloon(text: wardLine ?? context.c('ward.l${level.number}.win'), calm: true),
                    const SizedBox(height: 14),
                    Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: [
                      OutlinedButton(onPressed: () => context.go('/map'), child: Text(l.back)),
                      OutlinedButton(onPressed: onClose, child: Text(l.rules)),
                      ElevatedButton(
                        autofocus: true,
                        key: const ValueKey('next'),
                        onPressed: () => context.go(last ? '/ending' : '/level/${level.number + 1}'),
                        child: Text(last ? l.endingTitle : l.nextLevel),
                      ),
                    ]),
                  ]),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
