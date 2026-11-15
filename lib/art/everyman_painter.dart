import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../domain/progress.dart';
import 'palette.dart';

/// Everyman, drawn in layers. Each Stage adds the look of the Spirit Gear
/// from [gearByStage], so Stage 0 is a grey ordinary person and Stage 7 is a
/// radiant comic hero.
class EverymanPainter extends CustomPainter {
  EverymanPainter(this.stage, {this.glow = 0});
  final int stage;

  /// 0..1 animation value for the Stage 7 aura pulse.
  final double glow;

  bool has(String gear) => gearForStage(stage).contains(gear);

  Paint get _ink => Paint()
    ..color = Palette.ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = Palette.outline
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  void _shape(Canvas c, Path p, Color fill) {
    c.drawPath(p, Paint()..color = fill);
    c.drawPath(p, _ink);
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Design box 100 x 160, centered and scaled to fit.
    final s = math.min(size.width / 100, size.height / 160);
    canvas.save();
    canvas.translate((size.width - 100 * s) / 2, (size.height - 160 * s) / 2);
    canvas.scale(s);

    final hero = stage >= 4;
    final slump = stage == 0 ? 5.0 : (stage < 3 ? 2.0 : 0.0);
    final suit = stage == 0 ? Palette.ashGrey : Palette.electricBlue;
    final trunks = stage >= 2 ? Palette.gold : (stage == 0 ? const Color(0xFF6B7385) : Palette.navyLight);
    final headC = Offset(50, 26 + slump);
    final shoulderY = 44 + slump;
    final shoulderHalf = stage == 0 ? 13.0 : (hero ? 19.0 : 16.0);

    // Aura (Stage 7) and halo ring (Stage 6+).
    if (has('crown_of_rules')) {
      final aura = Paint()
        ..color = Palette.gold.withValues(alpha: 0.35 + 0.25 * glow)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);
      canvas.drawOval(const Rect.fromLTWH(10, 0, 80, 160), aura);
    }
    if (has('gate_key')) {
      canvas.drawOval(
          Rect.fromCenter(center: headC.translate(0, -17), width: 34, height: 9),
          Paint()
            ..color = Palette.cyanGlow
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 3));
    }

    // Cape: stub at Stage 2, full flowing cape at Stage 6.
    if (has('makers_glove')) {
      final full = has('gate_key');
      final cape = Path()
        ..moveTo(50 - shoulderHalf, shoulderY)
        ..lineTo(50 + shoulderHalf, shoulderY);
      if (full) {
        cape
          ..quadraticBezierTo(84, 100, 92, 150)
          ..lineTo(70, 142)
          ..lineTo(56, 152)
          ..lineTo(40, 142)
          ..lineTo(14, 150)
          ..quadraticBezierTo(18, 100, 50 - shoulderHalf, shoulderY);
      } else {
        cape
          ..lineTo(50 + shoulderHalf + 4, shoulderY + 26)
          ..lineTo(50 - shoulderHalf - 4, shoulderY + 26)
          ..close();
      }
      _shape(canvas, cape, Palette.signalRed);
    }

    // Legs.
    final waistY = 92 + slump * 0.5;
    final stance = hero ? 14.0 : 9.0;
    for (final side in [-1.0, 1.0]) {
      final leg = Path()
        ..moveTo(50 + side * 2, waistY)
        ..lineTo(50 + side * 10, waistY)
        ..lineTo(50 + side * (stance + 6), 148)
        ..lineTo(50 + side * stance - side * 2, 148)
        ..close();
      _shape(canvas, leg, suit);
    }

    // Boots and speed trails (Stage 5).
    final bootColor = has('wind_boots') ? Palette.signalRed : Palette.ink;
    for (final side in [-1.0, 1.0]) {
      final x = 50 + side * (stance + 2);
      final boot = Path()
        ..addRRect(RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(x + side * 2, 150), width: 16, height: has('wind_boots') ? 14 : 8),
            const Radius.circular(3)));
      _shape(canvas, boot, bootColor);
    }
    if (has('wind_boots')) {
      final trail = Paint()
        ..color = Palette.cyanGlow
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 3; i++) {
        canvas.drawLine(Offset(4 + i * 4.0, 146 + i * 4.0), Offset(24 + i * 3.0, 146 + i * 4.0), trail);
        canvas.drawLine(Offset(96 - i * 4.0, 146 + i * 4.0), Offset(76 - i * 3.0, 146 + i * 4.0), trail);
      }
    }

    // Torso and trunks.
    final torso = Path()
      ..moveTo(50 - shoulderHalf, shoulderY)
      ..lineTo(50 + shoulderHalf, shoulderY)
      ..lineTo(60, waistY)
      ..lineTo(40, waistY)
      ..close();
    _shape(canvas, torso, suit);
    final belt = Path()..addRect(Rect.fromLTRB(40, waistY - 7, 60, waistY + 2));
    _shape(canvas, belt, trunks);

    // Chest emblem (Stage 4): a gold star, glowing.
    if (has('echo_badge')) {
      final c = Offset(50, shoulderY + 18);
      final star = Path();
      for (var i = 0; i < 10; i++) {
        final r = i.isEven ? 9.0 : 4.0;
        final a = -math.pi / 2 + i * math.pi / 5;
        final p = c + Offset(math.cos(a) * r, math.sin(a) * r);
        i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
      }
      star.close();
      canvas.drawPath(
          star,
          Paint()
            ..color = Palette.gold
            ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 3));
      canvas.drawPath(star, _ink..strokeWidth = 1.6);
    } else if (stage >= 1) {
      canvas.drawCircle(Offset(50, shoulderY + 18), 5, Paint()..color = Palette.navyLight);
    }

    // Arms. From Stage 4 the right arm is raised in a fist.
    final armPaint = Paint()
      ..color = suit
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;
    final armInk = Paint()
      ..color = Palette.ink
      ..strokeWidth = 9 + Palette.outline * 2
      ..strokeCap = StrokeCap.round;
    final lShoulder = Offset(50 - shoulderHalf, shoulderY + 3);
    final rShoulder = Offset(50 + shoulderHalf, shoulderY + 3);
    final lHand = Offset(50 - shoulderHalf - 6, 86 + slump);
    final rHand = hero ? Offset(50 + shoulderHalf + 10, 8) : Offset(50 + shoulderHalf + 6, 86 + slump);
    for (final seg in [(lShoulder, lHand), (rShoulder, rHand)]) {
      canvas.drawLine(seg.$1, seg.$2, armInk);
      canvas.drawLine(seg.$1, seg.$2, armPaint);
    }
    final gloveColor = has('makers_glove') ? Palette.gold : Palette.skin;
    for (final h in [lHand, rHand]) {
      canvas.drawCircle(h, 6.5, Paint()..color = gloveColor);
      canvas.drawCircle(h, 6.5, _ink..strokeWidth = 2.4);
    }

    // Spark Pencil (Stage 1) in the left hand.
    if (has('spark_pencil')) {
      final pencil = Path()
        ..moveTo(lHand.dx - 2, lHand.dy - 18)
        ..lineTo(lHand.dx + 3, lHand.dy - 18)
        ..lineTo(lHand.dx + 3, lHand.dy + 6)
        ..lineTo(lHand.dx + 0.5, lHand.dy + 12)
        ..lineTo(lHand.dx - 2, lHand.dy + 6)
        ..close();
      _shape(canvas, pencil, Palette.gold);
      canvas.drawCircle(lHand.translate(0.5, 14), 3,
          Paint()
            ..color = Palette.cyanGlow
            ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 3));
    }

    // Voice Charm (Stage 3): a small pendant.
    if (has('voice_charm')) {
      canvas.drawCircle(Offset(50, shoulderY + 4), 3.5, Paint()..color = Palette.mint);
      canvas.drawCircle(Offset(50, shoulderY + 4), 3.5, _ink..strokeWidth = 1.5);
    }

    // Head.
    final head = Path()..addOval(Rect.fromCircle(center: headC, radius: 12));
    _shape(canvas, head, Palette.skin);
    // Hair.
    final hair = Path()
      ..moveTo(headC.dx - 12, headC.dy - 1)
      ..quadraticBezierTo(headC.dx - 10, headC.dy - 16, headC.dx + 2, headC.dy - 13)
      ..quadraticBezierTo(headC.dx + 13, headC.dy - 12, headC.dx + 12, headC.dy - 1)
      ..quadraticBezierTo(headC.dx, headC.dy - 8, headC.dx - 12, headC.dy - 1)
      ..close();
    _shape(canvas, hair, Palette.ink);
    // Eyes: tired dashes at Stage 0, determined from Stage 1.
    final eye = Paint()
      ..color = Palette.ink
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    if (stage == 0) {
      canvas.drawLine(headC.translate(-6, 2), headC.translate(-2, 3), eye);
      canvas.drawLine(headC.translate(2, 3), headC.translate(6, 2), eye);
    } else {
      canvas.drawLine(headC.translate(-7, -1), headC.translate(-2, 1), eye);
      canvas.drawLine(headC.translate(2, 1), headC.translate(7, -1), eye);
      canvas.drawCircle(headC.translate(-4.5, 2.5), 1.5, Paint()..color = Palette.ink);
      canvas.drawCircle(headC.translate(4.5, 2.5), 1.5, Paint()..color = Palette.ink);
    }
    // Mouth.
    final mouth = Path();
    if (stage == 0) {
      mouth
        ..moveTo(headC.dx - 3, headC.dy + 8)
        ..lineTo(headC.dx + 3, headC.dy + 8);
    } else {
      mouth
        ..moveTo(headC.dx - 4, headC.dy + 6.5)
        ..quadraticBezierTo(headC.dx, headC.dy + 9.5, headC.dx + 4, headC.dy + 6.5);
    }
    canvas.drawPath(mouth, _ink..strokeWidth = 1.8..style = PaintingStyle.stroke);

    // Headband with tails (Stage 3).
    if (has('voice_charm')) {
      final band = Path()..addRect(Rect.fromLTRB(headC.dx - 12.5, headC.dy - 6, headC.dx + 12.5, headC.dy - 2));
      _shape(canvas, band, Palette.signalRed);
      final tails = Path()
        ..moveTo(headC.dx - 12, headC.dy - 5)
        ..lineTo(headC.dx - 26, headC.dy - 1)
        ..lineTo(headC.dx - 22, headC.dy + 4)
        ..close();
      _shape(canvas, tails, Palette.signalRed);
    }

    // Crown of Rules (Stage 7).
    if (has('crown_of_rules')) {
      final top = headC.dy - 14;
      final crown = Path()
        ..moveTo(headC.dx - 11, top + 6)
        ..lineTo(headC.dx - 11, top - 4)
        ..lineTo(headC.dx - 5, top + 1)
        ..lineTo(headC.dx, top - 8)
        ..lineTo(headC.dx + 5, top + 1)
        ..lineTo(headC.dx + 11, top - 4)
        ..lineTo(headC.dx + 11, top + 6)
        ..close();
      canvas.drawPath(
          crown,
          Paint()
            ..color = Palette.gold
            ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 2));
      canvas.drawPath(crown, _ink..strokeWidth = 2);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(EverymanPainter old) => old.stage != stage || old.glow != glow;
}
