import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../art/comic.dart';
import '../../art/everyman_painter.dart';
import '../../art/palette.dart';
import '../../domain/progress.dart';
import '../../l10n/content.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../state/providers.dart';

extension L10nX on BuildContext {
  AppLocalizations get l => AppLocalizations.of(this);
  String get lang => Localizations.localeOf(this).languageCode;
  String c(String key) => tr(lang, key);
}

/// EN / 中文 switch. Rebuilds the app in place, no reload.
class LocaleSwitch extends ConsumerWidget {
  const LocaleSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final code = ref.watch(localeProvider).languageCode;
    return Semantics(
      label: context.l.language,
      child: SegmentedButton<String>(
        showSelectedIcon: false,
        style: SegmentedButton.styleFrom(
          backgroundColor: Palette.navy,
          selectedBackgroundColor: Palette.gold,
          selectedForegroundColor: Palette.ink,
          foregroundColor: Palette.paper,
          side: const BorderSide(color: Palette.ink, width: 2),
        ),
        segments: const [
          ButtonSegment(value: 'en', label: Text('EN')),
          ButtonSegment(value: 'zh', label: Text('中文')),
        ],
        selected: {code},
        onSelectionChanged: (s) => ref.read(localeProvider.notifier).set(s.first),
      ),
    );
  }
}

/// Comic panel container: ink border, hard shadow, navy fill with halftone.
class ComicPanel extends StatelessWidget {
  const ComicPanel({
    super.key,
    required this.child,
    this.accent = Palette.electricBlue,
    this.padding = const EdgeInsets.all(14),
    this.selected = false,
    this.conflict = false,
    this.disabled = false,
    this.hinted = false,
  });
  final Widget child;
  final Color accent;
  final EdgeInsets padding;
  final bool selected, conflict, disabled, hinted;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: RuleCardPainter(
          accent: accent, selected: selected, conflict: conflict, disabled: disabled, hinted: hinted),
      child: Padding(
        padding: padding.add(const EdgeInsets.only(right: 5, bottom: 5, left: 8)),
        child: child,
      ),
    );
  }
}

/// Everyman with an optional pulse for the final stage.
class HeroFigure extends StatefulWidget {
  const HeroFigure({super.key, required this.stage, this.size = 160});
  final int stage;
  final double size;

  @override
  State<HeroFigure> createState() => _HeroFigureState();
}

class _HeroFigureState extends State<HeroFigure> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(HeroFigure old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (widget.stage >= maxStage && !_c.isAnimating) {
      _c.repeat(reverse: true);
    } else if (widget.stage < maxStage) {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Everyman, ${context.l.stage(widget.stage)}',
      child: SizedBox(
        width: widget.size * 100 / 160,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, _) => CustomPaint(painter: EverymanPainter(widget.stage, glow: _c.value)),
        ),
      ),
    );
  }
}

class GearList extends StatelessWidget {
  const GearList({super.key, required this.stage, this.highlightLast = false});
  final int stage;
  final bool highlightLast;

  @override
  Widget build(BuildContext context) {
    final gear = gearForStage(stage);
    if (gear.isEmpty) {
      return Text(context.l.noGear, style: const TextStyle(color: Palette.ashGrey, fontStyle: FontStyle.italic));
    }
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (var i = 0; i < gear.length; i++)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: highlightLast && i == gear.length - 1 ? Palette.gold : Palette.navyLight,
              border: Border.all(color: Palette.ink, width: 2),
            ),
            child: Text(context.c('gear.${gear[i]}'),
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: highlightLast && i == gear.length - 1 ? Palette.ink : Palette.paper)),
          ),
      ],
    );
  }
}

/// WARD's face: a single red eye in a black visor.
class WardEyePainter extends CustomPainter {
  WardEyePainter({this.calm = false});
  final bool calm;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = math.min(size.width, size.height) / 2;
    canvas.drawCircle(c, r, Paint()..color = Palette.ink);
    canvas.drawCircle(
        c,
        r - 2,
        Paint()
          ..color = Palette.navyLight
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
    final iris = calm ? Palette.cyanGlow : Palette.signalRed;
    canvas.drawCircle(c, r * 0.45,
        Paint()
          ..color = iris
          ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 4));
    canvas.drawCircle(c, r * 0.18, Paint()..color = Palette.ink);
  }

  @override
  bool shouldRepaint(WardEyePainter old) => old.calm != calm;
}

class WardBalloon extends StatelessWidget {
  const WardBalloon({super.key, required this.text, this.thinking = false, this.calm = false});
  final String text;
  final bool thinking;
  final bool calm;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 52, height: 52, child: CustomPaint(painter: WardEyePainter(calm: calm))),
        const SizedBox(width: 6),
        Expanded(
          child: CustomPaint(
            painter: BalloonPainter(tailLeft: true, tailAnchor: 0.3),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 12, 16, 14),
              child: Semantics(
                liveRegion: true,
                label: 'WARD: $text',
                child: ExcludeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('WARD',
                          style: TextStyle(
                              color: Palette.signalRed, fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 2)),
                      const SizedBox(height: 2),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: Text(
                          thinking ? context.l.wardThinking : text,
                          key: ValueKey('$thinking$text'),
                          style: const TextStyle(color: Palette.ink, fontSize: 15, fontWeight: FontWeight.w600, height: 1.35),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
