import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../art/comic.dart';
import '../art/palette.dart';
import '../art/zone_painter.dart';
import '../state/providers.dart';
import 'widgets/common.dart';

class TitleScreen extends ConsumerWidget {
  const TitleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    final l = context.l;
    final started = progress.completed.isNotEmpty;
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: ZonePainter('title', freed: progress.isCompleted(7))),
          CustomPaint(painter: SpeedLinesPainter(color: Palette.electricBlue, center: const Offset(0.5, 0.42))),
          SafeArea(
            child: LayoutBuilder(builder: (context, c) {
              final narrow = c.maxWidth < 600;
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: c.maxHeight),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        const Align(alignment: Alignment.topRight, child: LocaleSwitch()),
                        SizedBox(height: narrow ? 12 : 36),
                        Text(l.appTitle, style: Palette.title(narrow ? 54 : 96), textAlign: TextAlign.center),
                        Text(l.subtitle,
                            style: Palette.title(narrow ? 22 : 32, color: Palette.cyanGlow), textAlign: TextAlign.center),
                        const SizedBox(height: 18),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 560),
                          child: ComicPanel(
                            accent: Palette.gold,
                            child: Text(l.tagline,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, height: 1.4)),
                          ),
                        ),
                        const SizedBox(height: 18),
                        HeroFigure(stage: progress.stage, size: narrow ? 170 : 220),
                        const SizedBox(height: 18),
                        ElevatedButton(
                          autofocus: true,
                          onPressed: () => context.go('/map'),
                          child: Text(started ? l.continueGame : l.start),
                        ),
                        if (kDebugMode) ...[
                          const SizedBox(height: 28),
                          const _StageGallery(),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

/// Debug-only preview of all eight hero stages.
class _StageGallery extends StatelessWidget {
  const _StageGallery();

  @override
  Widget build(BuildContext context) {
    return ComicPanel(
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 10,
        children: [
          for (var s = 0; s <= 7; s++)
            Column(mainAxisSize: MainAxisSize.min, children: [
              HeroFigure(stage: s, size: 110),
              Text('$s', style: const TextStyle(fontWeight: FontWeight.w900)),
            ]),
        ],
      ),
    );
  }
}
