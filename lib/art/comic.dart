import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'palette.dart';

/// Halftone dot overlay, drawn as a grid of circles whose radius grows
/// toward [focus] (0..1 in each axis).
class HalftonePainter extends CustomPainter {
  HalftonePainter({
    this.color = Palette.electricBlue,
    this.spacing = 12,
    this.maxRadius = 2.6,
    this.focus = const Offset(1, 0),
    this.opacity = 0.25,
  });
  final Color color;
  final double spacing;
  final double maxRadius;
  final Offset focus;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color.withValues(alpha: opacity);
    final f = Offset(focus.dx * size.width, focus.dy * size.height);
    final diag = math.sqrt(size.width * size.width + size.height * size.height);
    for (var y = 0.0; y < size.height + spacing; y += spacing) {
      final shift = ((y / spacing).round().isOdd) ? spacing / 2 : 0.0;
      for (var x = 0.0; x < size.width + spacing; x += spacing) {
        final c = Offset(x + shift, y);
        final t = 1 - ((c - f).distance / diag).clamp(0.0, 1.0);
        final r = maxRadius * t * t;
        if (r > 0.3) canvas.drawCircle(c, r, p);
      }
    }
  }

  @override
  bool shouldRepaint(HalftonePainter old) =>
      old.color != color || old.spacing != spacing || old.focus != focus;
}

/// Comic panel: ink outline, hard offset shadow, optional category stripe,
/// selection glow and a jagged "contradiction" burst.
class RuleCardPainter extends CustomPainter {
  RuleCardPainter({
    required this.accent,
    this.selected = false,
    this.conflict = false,
    this.disabled = false,
    this.hinted = false,
  });
  final Color accent;
  final bool selected;
  final bool conflict;
  final bool disabled;
  final bool hinted;

  @override
  void paint(Canvas canvas, Size size) {
    const shadow = 5.0;
    final rect = Rect.fromLTWH(0, 0, size.width - shadow, size.height - shadow);
    final shadowRect = rect.shift(const Offset(shadow, shadow));
    canvas.drawRect(shadowRect, Paint()..color = Palette.ink);

    if (selected || hinted) {
      canvas.drawRect(
          rect.inflate(3),
          Paint()
            ..color = (hinted ? Palette.mint : Palette.cyanGlow).withValues(alpha: 0.9)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4
            ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 4));
    }

    canvas.drawRect(rect, Paint()..color = disabled ? const Color(0xFF2A3350) : Palette.navy);
    canvas.save();
    canvas.clipRect(rect);
    HalftonePainter(color: accent, spacing: 10, maxRadius: 2.2, opacity: 0.22)
        .paint(canvas, rect.size);
    canvas.restore();

    // category stripe
    canvas.drawRect(Rect.fromLTWH(rect.left, rect.top, 8, rect.height),
        Paint()..color = disabled ? Palette.ashGrey : accent);

    canvas.drawRect(
        rect,
        Paint()
          ..color = Palette.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = Palette.outline);

    if (disabled) {
      final dash = Paint()
        ..color = Palette.ashGrey.withValues(alpha: 0.35)
        ..strokeWidth = 2;
      canvas.save();
      canvas.clipRect(rect);
      for (var x = -rect.height; x < rect.width; x += 14) {
        canvas.drawLine(Offset(x, rect.bottom), Offset(x + rect.height, rect.top), dash);
      }
      canvas.restore();
    }

    if (conflict) {
      final c = Offset(rect.right - 22, rect.top + 20);
      final burst = Path();
      const spikes = 10;
      for (var i = 0; i < spikes * 2; i++) {
        final r = i.isEven ? 18.0 : 9.0;
        final a = i * math.pi / spikes - math.pi / 2;
        final pt = c + Offset(math.cos(a) * r, math.sin(a) * r);
        i == 0 ? burst.moveTo(pt.dx, pt.dy) : burst.lineTo(pt.dx, pt.dy);
      }
      burst.close();
      canvas.drawPath(burst, Paint()..color = Palette.signalRed);
      canvas.drawPath(
          burst,
          Paint()
            ..color = Palette.ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2);
    }
  }

  @override
  bool shouldRepaint(RuleCardPainter old) =>
      old.accent != accent ||
      old.selected != selected ||
      old.conflict != conflict ||
      old.disabled != disabled ||
      old.hinted != hinted;
}

/// Speech balloon with ink outline and a tail pointing to [tailAnchor]
/// (fraction of width along the bottom or left edge).
class BalloonPainter extends CustomPainter {
  BalloonPainter({this.tailAnchor = 0.15, this.fill = Palette.paper, this.tailLeft = false});
  final double tailAnchor;
  final Color fill;
  final bool tailLeft;

  @override
  void paint(Canvas canvas, Size size) {
    const tail = 14.0;
    final body = RRect.fromRectAndRadius(
        Rect.fromLTWH(tailLeft ? tail : 0, 0, size.width - (tailLeft ? tail : 0),
            size.height - (tailLeft ? 0 : tail)),
        const Radius.circular(18));
    final path = Path()..addRRect(body);
    final t = Path();
    if (tailLeft) {
      final y = size.height * tailAnchor.clamp(0.2, 0.8);
      t
        ..moveTo(tail + 2, y - 10)
        ..lineTo(0, y + 6)
        ..lineTo(tail + 2, y + 6)
        ..close();
    } else {
      final x = size.width * tailAnchor;
      t
        ..moveTo(x, size.height - tail - 2)
        ..lineTo(x - 6, size.height)
        ..lineTo(x + 16, size.height - tail - 2)
        ..close();
    }
    final all = Path.combine(PathOperation.union, path, t);
    canvas.drawPath(all.shift(const Offset(4, 4)), Paint()..color = Palette.ink);
    canvas.drawPath(all, Paint()..color = fill);
    canvas.drawPath(
        all,
        Paint()
          ..color = Palette.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = Palette.outline);
  }

  @override
  bool shouldRepaint(BalloonPainter old) =>
      old.tailAnchor != tailAnchor || old.fill != fill || old.tailLeft != tailLeft;
}

/// Radiating speed lines behind a focal point, classic comic action backdrop.
class SpeedLinesPainter extends CustomPainter {
  SpeedLinesPainter({this.color = Palette.gold, this.center = const Offset(0.5, 0.5), this.count = 48});
  final Color color;
  final Offset center;
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(center.dx * size.width, center.dy * size.height);
    final r = size.longestSide;
    final p = Paint()..color = color.withValues(alpha: 0.18);
    for (var i = 0; i < count; i++) {
      final a = i * 2 * math.pi / count;
      final w = (i % 3 + 1) * 0.012;
      final path = Path()
        ..moveTo(c.dx, c.dy)
        ..lineTo(c.dx + math.cos(a - w) * r, c.dy + math.sin(a - w) * r)
        ..lineTo(c.dx + math.cos(a + w) * r, c.dy + math.sin(a + w) * r)
        ..close();
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(SpeedLinesPainter old) => old.color != color || old.center != center;
}
