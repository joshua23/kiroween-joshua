import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../art/palette.dart';
import '../art/zone_painter.dart';
import '../domain/models.dart';
import '../domain/progress.dart';
import '../state/providers.dart';
import 'widgets/common.dart';

const zoneIds = [
  'inkwell_vale', 'atelier_spire', 'murmur_hollow', 'echo_terrace',
  'lantern_gate', 'cinder_rail', 'ward_citadel',
];

LevelTheme themeOf(int n) => switch (n) {
      1 || 2 => LevelTheme.creation,
      3 || 4 => LevelTheme.speech,
      5 || 6 => LevelTheme.movement,
      _ => LevelTheme.combined,
    };

String themeLabel(BuildContext context, LevelTheme t) => switch (t) {
      LevelTheme.creation => context.l.themeCreation,
      LevelTheme.speech => context.l.themeSpeech,
      LevelTheme.movement => context.l.themeMovement,
      LevelTheme.combined => context.l.themeCombined,
    };

class MapScreen extends ConsumerWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(progressProvider);
    final remote = ref.watch(remoteProvider);
    final l = context.l;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Palette.deepNavy,
        leading: IconButton(
          tooltip: 'Home',
          icon: const Icon(Icons.home),
          onPressed: () => context.go('/'),
        ),
        title: Text(l.levelMap, style: Palette.title(26)),
        actions: const [Padding(padding: EdgeInsets.all(8), child: LocaleSwitch())],
      ),
      body: LayoutBuilder(builder: (context, c) {
        final wide = c.maxWidth >= 900;
        final heroPanel = ComicPanel(
          accent: Palette.gold,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              HeroFigure(stage: p.stage, size: 200),
              const SizedBox(height: 8),
              Text(l.stage(p.stage), style: Palette.title(22)),
              const SizedBox(height: 8),
              Text(l.gear, style: const TextStyle(fontWeight: FontWeight.w900, color: Palette.cyanGlow)),
              const SizedBox(height: 6),
              GearList(stage: p.stage),
              if (!remote.available) ...[
                const SizedBox(height: 10),
                Text(l.offlineMode, style: const TextStyle(fontSize: 12, color: Palette.ashGrey)),
              ],
              if (p.isCompleted(levelCount)) ...[
                const SizedBox(height: 10),
                OutlinedButton(onPressed: () => context.go('/ending'), child: Text(l.endingTitle)),
              ],
            ],
          ),
        );
        final tiles = Wrap(
          spacing: 16,
          runSpacing: 16,
          alignment: WrapAlignment.center,
          children: [for (var n = 1; n <= levelCount; n++) _ZoneTile(number: n, progress: p)],
        );
        final content = wide
            ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(width: 300, child: heroPanel),
                const SizedBox(width: 24),
                Expanded(child: tiles),
              ])
            : Column(children: [heroPanel, const SizedBox(height: 20), tiles]);
        return SingleChildScrollView(padding: const EdgeInsets.all(20), child: content);
      }),
    );
  }
}

class _ZoneTile extends StatelessWidget {
  const _ZoneTile({required this.number, required this.progress});
  final int number;
  final Progress progress;

  @override
  Widget build(BuildContext context) {
    final unlocked = progress.isUnlocked(number);
    final done = progress.isCompleted(number);
    final zone = zoneIds[number - 1];
    final theme = themeOf(number);
    final l = context.l;
    final status = done ? l.completedTag : (unlocked ? '' : l.locked);
    return Semantics(
      button: true,
      enabled: unlocked,
      label: '${l.level(number)}: ${context.c('zone.$zone.name')}. ${themeLabel(context, theme)}. $status',
      child: SizedBox(
        width: 260,
        child: InkWell(
          onTap: unlocked ? () => context.go('/level/$number') : null,
          child: ComicPanel(
            accent: Palette.theme(theme),
            disabled: !unlocked,
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 120,
                  child: Stack(fit: StackFit.expand, children: [
                    CustomPaint(painter: ZonePainter(zone, freed: done)),
                    if (!unlocked) const Center(child: Icon(Icons.lock, size: 42, color: Palette.ashGrey)),
                    if (done)
                      Positioned(
                        right: 6,
                        top: 6,
                        child: Container(
                          color: Palette.gold,
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          child: Text(l.completedTag,
                              style: const TextStyle(color: Palette.ink, fontWeight: FontWeight.w900)),
                        ),
                      ),
                  ]),
                ),
                const SizedBox(height: 8),
                Text(l.level(number), style: TextStyle(color: Palette.theme(theme), fontWeight: FontWeight.w900)),
                Text(context.c('zone.$zone.name'), style: Palette.title(20, color: Palette.paper)),
                Text(themeLabel(context, theme),
                    style: const TextStyle(fontSize: 12, color: Palette.cyanGlow, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
