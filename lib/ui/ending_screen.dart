import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../art/comic.dart';
import '../art/palette.dart';
import '../art/zone_painter.dart';
import '../state/providers.dart';
import 'widgets/common.dart';

class EndingScreen extends ConsumerWidget {
  const EndingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(progressProvider);
    final l = context.l;
    return Scaffold(
      body: Stack(fit: StackFit.expand, children: [
        CustomPaint(painter: ZonePainter('ward_citadel', freed: true)),
        CustomPaint(painter: SpeedLinesPainter(color: Palette.gold, center: const Offset(0.5, 0.45), count: 64)),
        SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Align(alignment: Alignment.topRight, child: LocaleSwitch()),
                  Text(l.endingTitle, style: Palette.title(52), textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  HeroFigure(stage: p.stage, size: 260),
                  const SizedBox(height: 8),
                  GearList(stage: p.stage, highlightLast: true),
                  const SizedBox(height: 16),
                  WardBalloon(text: context.c('ward.l7.win'), calm: true),
                  const SizedBox(height: 16),
                  ComicPanel(
                    accent: Palette.gold,
                    child: Text(l.endingBody,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 17, height: 1.5, fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(autofocus: true, onPressed: () => context.go('/map'), child: Text(l.endingBack)),
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}
