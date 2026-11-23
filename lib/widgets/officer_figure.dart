import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The RISDA officer drawing shared by the Log masuk page and the welcome
/// screen (22-Nov-2026): green cap with a gold dot, blue shirt with a gold
/// badge, a clipboard in the left hand. Drawn on the 300 x 300 grid with the
/// body centred on x = 104, feet at y = 281.
///
/// The right arm is given as two angles in radians (0 = pointing right,
/// positive = downwards): [upper] for shoulder to elbow and [fore] for elbow
/// to hand. [thumb] 0..1 grows a thumbs-up; [open] draws an open waving
/// palm instead. [stepL] / [stepR] lift each foot (px) for walking,
/// [blink] closes the eyes, [breathe] lifts the upper body a little (px).
void paintRisdaOfficer(
  Canvas c, {
  required double upper,
  required double fore,
  double thumb = 0,
  bool open = false,
  double stepL = 0,
  double stepR = 0,
  bool blink = false,
  double breathe = 0,
}) {
  const x = 104.0;
  const skin = Color(0xFFC99A6E);
  const shirt = Color(0xFF3E6E8E);
  const shirtDark = Color(0xFF335C77);
  const trousers = Color(0xFF3E3A44);
  const cap = Color(0xFF24402B);
  const shoe = Color(0xFF2A2118);
  const gold = Color(0xFFE6B64A);
  final fill = Paint();

  // Legs and shoes.
  for (final (left, lift) in [(x - 18, stepL), (x + 3, stepR)]) {
    c
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, 200, 15, 76 - lift),
          const Radius.circular(6),
        ),
        fill..color = trousers,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left - 4 + (left < x ? 0 : 3), 272 - lift, 21, 9),
          const Radius.circular(4),
        ),
        fill..color = shoe,
      );
  }

  c
    ..save()
    ..translate(0, -breathe);

  // Shirt, collar and RISDA badge.
  c
    ..drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(x - 28, 128, 56, 82),
        const Radius.circular(18),
      ),
      fill..color = shirt,
    )
    ..drawPath(
      Path()
        ..moveTo(x - 12, 128)
        ..lineTo(x, 142)
        ..lineTo(x + 12, 128)
        ..close(),
      Paint()..color = skin,
    )
    ..drawCircle(const Offset(x + 14, 156), 5, Paint()..color = gold);

  // Left arm down, holding the clipboard against the body.
  final arm = Paint()
    ..color = shirtDark
    ..strokeWidth = 13
    ..strokeCap = StrokeCap.round;
  c
    ..drawLine(const Offset(x - 26, 140), const Offset(x - 32, 186), arm)
    ..drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(x - 50, 168, 30, 38),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFF8A6E4B),
    )
    ..drawRect(
      const Rect.fromLTWH(x - 46, 174, 22, 28),
      Paint()..color = Colors.white,
    );
  final lines = Paint()
    ..color = const Color(0xFFB8AE9C)
    ..strokeWidth = 1.4;
  for (var y = 181.0; y < 200; y += 6) {
    c.drawLine(Offset(x - 42, y), Offset(x - 28, y), lines);
  }
  c.drawCircle(const Offset(x - 32, 188), 6, Paint()..color = skin);

  // Right arm.
  const shoulder = Offset(x + 24, 142);
  final elbow = shoulder + Offset(math.cos(upper) * 30, math.sin(upper) * 30);
  final hand = elbow + Offset(math.cos(fore) * 26, math.sin(fore) * 26);
  c
    ..drawLine(shoulder, elbow, arm)
    ..drawLine(elbow, hand, arm);
  if (open) {
    // Open palm: a slightly bigger hand with four short fingers.
    final p = Paint()
      ..color = skin
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 4; i++) {
      final a = fore - 0.55 + i * 0.36;
      c.drawLine(hand, hand + Offset(math.cos(a) * 13, math.sin(a) * 13), p);
    }
    c.drawCircle(hand, 8.5, Paint()..color = skin);
  } else {
    c.drawCircle(hand, 8, Paint()..color = skin);
    if (thumb > 0.3) {
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: hand + Offset(0, -10 * thumb),
            width: 6,
            height: 12 * thumb,
          ),
          const Radius.circular(3),
        ),
        Paint()..color = skin,
      );
    }
  }

  // Head: neck, face, eyes, a calm smile, and the cap.
  c
    ..drawRect(const Rect.fromLTWH(x - 6, 118, 12, 12), Paint()..color = skin)
    ..drawCircle(const Offset(x, 106), 21, Paint()..color = skin);
  final eye = Paint()..color = shoe;
  for (final ex in const [x - 7, x + 7]) {
    if (blink) {
      c.drawLine(
        Offset(ex - 2.4, 106),
        Offset(ex + 2.4, 106),
        eye
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round,
      );
    } else {
      c.drawCircle(Offset(ex, 106), 2, eye);
    }
  }
  c
    ..drawArc(
      Rect.fromCenter(center: const Offset(x, 112), width: 12, height: 8),
      0.2,
      math.pi - 0.4,
      false,
      Paint()
        ..color = const Color(0xFF6B4A30)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    )
    ..drawArc(
      Rect.fromCircle(center: const Offset(x, 98), radius: 22),
      math.pi,
      math.pi,
      true,
      Paint()..color = cap,
    )
    ..drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(x - 4, 94, 32, 6),
        const Radius.circular(3),
      ),
      Paint()..color = cap,
    )
    ..drawCircle(const Offset(x - 2, 86), 3.4, Paint()..color = gold)
    ..restore();
}
