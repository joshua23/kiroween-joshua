import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'comic.dart';
import 'palette.dart';

/// Zone backdrops. Each zone gets a starfield, a horizon, and a silhouette
/// motif that makes its invisible rule visible: a gate, a wall, a filter
/// grid, a curtain. [freed] brightens the scene once the zone is freed.
class ZonePainter extends CustomPainter {
  ZonePainter(this.zoneId, {this.freed = false});
  final String zoneId;
  final bool freed;

  static final _rng = math.Random(7);
  static final _stars = List.generate(
      70, (_) => Offset(_rng.nextDouble(), _rng.nextDouble() * 0.7));

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final sky = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: freed
            ? [Palette.navyLight, const Color(0xFF3B5BA8), Palette.gold.withValues(alpha: 0.6)]
            : [Palette.deepNavy, Palette.navy, Palette.navyLight],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, sky);

    final star = Paint()..color = Palette.cyanGlow.withValues(alpha: 0.7);
    for (final s in _stars) {
      canvas.drawCircle(Offset(s.dx * w, s.dy * h), 1.1, star);
    }

    // The watcher: WARD's eye looming over every zone until freed.
    if (!freed) {
      final eyeC = Offset(w * 0.82, h * 0.2);
      final r = math.min(w, h) * 0.09;
      canvas.drawCircle(eyeC, r * 1.8,
          Paint()
            ..color = Palette.signalRed.withValues(alpha: 0.18)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18));
      final lid = Path()
        ..moveTo(eyeC.dx - r * 1.6, eyeC.dy)
        ..quadraticBezierTo(eyeC.dx, eyeC.dy - r * 1.4, eyeC.dx + r * 1.6, eyeC.dy)
        ..quadraticBezierTo(eyeC.dx, eyeC.dy + r * 1.4, eyeC.dx - r * 1.6, eyeC.dy)
        ..close();
      canvas.drawPath(lid, Paint()..color = Palette.ink);
      canvas.drawCircle(eyeC, r * 0.55, Paint()..color = Palette.signalRed);
      canvas.drawCircle(eyeC, r * 0.2, Paint()..color = Palette.ink);
    } else {
      SpeedLinesPainter(color: Palette.gold, center: const Offset(0.5, 0.75)).paint(canvas, size);
    }

    final ground = Paint()..color = Palette.ink;
    final groundTop = h * 0.78;
    canvas.drawRect(Rect.fromLTRB(0, groundTop, w, h), ground);

    final motif = Paint()..color = Palette.ink;
    final line = Paint()
      ..color = (freed ? Palette.gold : Palette.electricBlue).withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    switch (zoneId) {
      case 'inkwell_vale':
        // Hills and a locked schoolhouse with a ladder of diplomas.
        final hills = Path()..moveTo(0, groundTop);
        for (var i = 0; i <= 6; i++) {
          hills.quadraticBezierTo(w * (i + 0.5) / 6, groundTop - h * 0.12, w * (i + 1) / 6, groundTop);
        }
        hills.lineTo(w, h);
        hills.lineTo(0, h);
        canvas.drawPath(hills, motif);
        final house = Rect.fromLTWH(w * 0.12, groundTop - h * 0.26, w * 0.16, h * 0.2);
        canvas.drawRect(house, motif);
        canvas.drawRect(house, line);
        final roof = Path()
          ..moveTo(house.left - 10, house.top)
          ..lineTo(house.center.dx, house.top - h * 0.1)
          ..lineTo(house.right + 10, house.top)
          ..close();
        canvas.drawPath(roof, motif);
        canvas.drawPath(roof, line);
      case 'atelier_spire':
        // One tall spire, every window facing the same way.
        final spire = Rect.fromLTWH(w * 0.42, h * 0.12, w * 0.16, groundTop - h * 0.12);
        canvas.drawRect(spire, motif);
        canvas.drawRect(spire, line);
        for (var y = spire.top + 16; y < spire.bottom - 16; y += 24) {
          canvas.drawRect(Rect.fromLTWH(spire.left + 8, y, spire.width - 16, 10),
              Paint()..color = (freed ? Palette.gold : Palette.electricBlue).withValues(alpha: 0.5));
        }
        // The district fence.
        if (!freed) {
          for (var x = 0.0; x < w; x += 18) {
            canvas.drawLine(Offset(x, groundTop), Offset(x, groundTop - h * 0.08), line);
          }
          canvas.drawLine(Offset(0, groundTop - h * 0.06), Offset(w, groundTop - h * 0.06), line);
        }
      case 'murmur_hollow':
        // An assembly hall with a filter grid over its doors.
        final hall = Path()
          ..moveTo(w * 0.2, groundTop)
          ..lineTo(w * 0.2, groundTop - h * 0.22)
          ..lineTo(w * 0.5, groundTop - h * 0.36)
          ..lineTo(w * 0.8, groundTop - h * 0.22)
          ..lineTo(w * 0.8, groundTop)
          ..close();
        canvas.drawPath(hall, motif);
        canvas.drawPath(hall, line);
        if (!freed) {
          final grid = Rect.fromLTWH(w * 0.42, groundTop - h * 0.16, w * 0.16, h * 0.16);
          for (var x = grid.left; x <= grid.right; x += 8) {
            canvas.drawLine(Offset(x, grid.top), Offset(x, grid.bottom), line);
          }
          for (var y = grid.top; y <= grid.bottom; y += 8) {
            canvas.drawLine(Offset(grid.left, y), Offset(grid.right, y), line);
          }
        }
      case 'echo_terrace':
        // Terraced steps and concentric echo rings trapped in a box.
        for (var i = 0; i < 4; i++) {
          canvas.drawRect(
              Rect.fromLTWH(w * 0.1 + i * w * 0.05, groundTop - (i + 1) * h * 0.05, w * 0.8 - i * w * 0.1, h * 0.05),
              motif);
        }
        final c = Offset(w * 0.5, groundTop - h * 0.32);
        final box = Rect.fromCenter(center: c, width: w * 0.22, height: h * 0.2);
        for (var r = 10.0; r < (freed ? w * 0.6 : w * 0.1); r += 14) {
          canvas.drawCircle(c, r, line);
        }
        if (!freed) canvas.drawRect(box, line..strokeWidth = 3);
      case 'lantern_gate':
        // Two walls, two lantern colors, one gate.
        canvas.drawRect(Rect.fromLTWH(0, groundTop - h * 0.3, w * 0.4, h * 0.3), motif);
        canvas.drawRect(Rect.fromLTWH(w * 0.6, groundTop - h * 0.3, w * 0.4, h * 0.3), motif);
        final gate = Rect.fromLTWH(w * 0.4, groundTop - h * 0.34, w * 0.2, h * 0.34);
        canvas.drawRect(gate, line);
        if (!freed) {
          for (var x = gate.left + 8; x < gate.right; x += 10) {
            canvas.drawLine(Offset(x, gate.top), Offset(x, gate.bottom), line);
          }
        }
        canvas.drawCircle(Offset(w * 0.2, groundTop - h * 0.34), 8, Paint()..color = Palette.gold);
        canvas.drawCircle(Offset(w * 0.8, groundTop - h * 0.34), 8, Paint()..color = Palette.signalRed);
      case 'cinder_rail':
        // A track and the last train under a big clock.
        canvas.drawLine(Offset(0, groundTop - 4), Offset(w, groundTop - 4), line..strokeWidth = 3);
        final train = RRect.fromRectAndRadius(
            Rect.fromLTWH(w * (freed ? 0.55 : 0.3), groundTop - h * 0.16, w * 0.4, h * 0.12),
            const Radius.circular(8));
        canvas.drawRRect(train, motif);
        canvas.drawRRect(train, line);
        final clock = Offset(w * 0.15, h * 0.25);
        canvas.drawCircle(clock, h * 0.08, motif);
        canvas.drawCircle(clock, h * 0.08, line);
        canvas.drawLine(clock, clock.translate(0, -h * 0.06), line);
        canvas.drawLine(clock, clock.translate(-h * 0.02, -h * 0.05), line);
      case 'title':
        // A skyline of identical towers under WARD's eye.
        final rnd = math.Random(3);
        var x = 0.0;
        while (x < w) {
          final bw = w * (0.04 + rnd.nextDouble() * 0.05);
          final bh = h * (0.12 + rnd.nextDouble() * 0.22);
          final b = Rect.fromLTWH(x, groundTop - bh, bw, bh);
          canvas.drawRect(b, motif);
          canvas.drawRect(b, line..strokeWidth = 1.5);
          for (var wy = b.top + 8; wy < b.bottom - 6; wy += 14) {
            canvas.drawRect(Rect.fromLTWH(b.left + 4, wy, bw - 8, 4),
                Paint()..color = Palette.electricBlue.withValues(alpha: 0.25));
          }
          x += bw + 4;
        }
      case 'ward_citadel':
      default:
        // A citadel behind a heavy curtain; the curtain parts when freed.
        final tower = Path()
          ..moveTo(w * 0.35, groundTop)
          ..lineTo(w * 0.4, h * 0.2)
          ..lineTo(w * 0.5, h * 0.08)
          ..lineTo(w * 0.6, h * 0.2)
          ..lineTo(w * 0.65, groundTop)
          ..close();
        canvas.drawPath(tower, motif);
        canvas.drawPath(tower, line);
        // Closed: drapes leave a narrow slit; freed: drawn back to the edges.
        final open = freed ? w * 0.4 : w * 0.06;
        final curtain = Paint()..color = const Color(0xFF8E1B2A).withValues(alpha: 0.9);
        canvas.drawRect(Rect.fromLTWH(0, 0, w * 0.5 - open, groundTop), curtain);
        canvas.drawRect(Rect.fromLTWH(w * 0.5 + open, 0, w * 0.5 - open, groundTop), curtain);
        final fold = Paint()
          ..color = Palette.ink.withValues(alpha: 0.35)
          ..strokeWidth = 3;
        for (var x = 12.0; x < w * 0.5 - open; x += 24) {
          canvas.drawLine(Offset(x, 0), Offset(x, groundTop), fold);
          canvas.drawLine(Offset(w - x, 0), Offset(w - x, groundTop), fold);
        }
    }

    HalftonePainter(color: Palette.cyanGlow, spacing: 14, maxRadius: 2, focus: const Offset(0, 1), opacity: 0.12)
        .paint(canvas, size);
  }

  @override
  bool shouldRepaint(ZonePainter old) => old.zoneId != zoneId || old.freed != freed;
}
