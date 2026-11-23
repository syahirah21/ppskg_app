import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The "one map, three layers" picture used on the onboarding pages and on
/// Log masuk: one plot of land, tilted like a GIS map, with a layer per app
/// (PPSKG lots, RPG disease spots, Agronomi sample points) stacked on it.
/// Every layer is drawn on a 200 x 200 grid.

/// Which layer.
enum MapLayer { base, ppskg, rpg, agronomi }

/// How it is coloured: [paper] on the light onboarding pages, [onGold] as
/// outlines over the gold Log masuk scene.
enum MapLook { paper, onGold }

/// The six lots, shared by every layer.
const _lots = <List<Offset>>[
  [Offset(14, 26), Offset(66, 16), Offset(76, 58), Offset(24, 68)],
  [Offset(84, 20), Offset(138, 14), Offset(144, 56), Offset(90, 64)],
  [Offset(150, 18), Offset(188, 24), Offset(184, 62), Offset(150, 58)],
  [Offset(16, 116), Offset(70, 108), Offset(78, 150), Offset(22, 158)],
  [Offset(90, 112), Offset(144, 108), Offset(148, 150), Offset(94, 156)],
  [Offset(154, 114), Offset(188, 118), Offset(184, 156), Offset(152, 154)],
];

Path _poly(List<Offset> pts) => Path()..addPolygon(pts, true);

/// The six lots, for drawing over the map (on the same 200 x 200 grid).
List<List<Offset>> get mapLots => _lots;

/// Middle of each lot on the 200 x 200 grid.
final mapLotCentres = [
  for (final lot in _lots)
    lot.reduce((a, b) => a + b) / lot.length.toDouble(),
];

/// Paints one layer. [pulse] (0..1, repeating) drives the soft pulses;
/// [sheet] (0..1) fades in a see-through sheet behind the layer, used when
/// the layers lift apart.
class MapLayerPainter extends CustomPainter {
  final MapLayer layer;
  final MapLook look;
  final Animation<double> pulse;
  final double sheet;

  /// The PPSKG lot drawn as chosen (gold, with a marker), or null for none
  /// (Log masuk draws its own moving choice).
  final int? selectedLot;

  MapLayerPainter({
    required this.layer,
    required this.look,
    required this.pulse,
    this.sheet = 0,
    this.selectedLot = 1,
  }) : super(repaint: pulse);

  static const _ink = Color(0xFF17210F);
  static const _terracotta = Color(0xFFC2571A);
  static const _treated = Color(0xFF2F7A3D);
  static const _olive = Color(0xFF5E7A3A);
  static const _goldDeep = Color(0xFFA9790F);
  static const _teal = Color(0xFF1F6B6E);
  static const _leaf = Color(0xFF3E7A2E);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 200, size.height / 200);
    final rect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(0, 0, 200, 200),
      const Radius.circular(12),
    );
    final gold = look == MapLook.onGold;

    // The sheet the layer sits on.
    if (layer == MapLayer.base) {
      if (!gold) {
        canvas.drawRRect(
          rect.shift(const Offset(0, 10)),
          Paint()
            ..color = const Color(0x330E1C12)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
        );
      }
      canvas.drawRRect(
        rect,
        Paint()
          ..color = gold ? const Color(0x24FFFFFF) : const Color(0xFFFBF9F3),
      );
      canvas.drawRRect(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = gold ? const Color(0x3317210F) : const Color(0xFFE3DDCB),
      );
    } else if (sheet > 0 || gold) {
      final a = gold ? 1.0 : sheet;
      canvas.drawRRect(
        rect,
        Paint()
          ..color = (gold ? const Color(0x24FFFFFF) : const Color(0xB8FBF9F3))
              .withValues(alpha: (gold ? 0.14 : 0.72) * a),
      );
      canvas.drawRRect(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = _ink.withValues(alpha: (gold ? 0.2 : 0.16) * a),
      );
    }

    switch (layer) {
      case MapLayer.base:
        _base(canvas, gold);
      case MapLayer.ppskg:
        _ppskg(canvas, gold);
      case MapLayer.rpg:
        _rpg(canvas, gold);
      case MapLayer.agronomi:
        _agronomi(canvas, gold);
    }
    canvas.restore();
  }

  void _base(Canvas canvas, bool gold) {
    final contour = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = gold
          ? _ink.withValues(alpha: 0.14)
          : const Color(0xFFC9BE9C).withValues(alpha: 0.5);
    canvas.drawPath(
      Path()
        ..moveTo(0, 14)
        ..cubicTo(50, 4, 90, 22, 140, 10)
        ..cubicTo(170, 3, 190, 4, 200, 8),
      contour,
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, 182)
        ..cubicTo(40, 172, 90, 190, 140, 178)
        ..cubicTo(170, 171, 190, 172, 200, 176),
      contour,
    );
    if (!gold) {
      canvas.drawLine(
        const Offset(44, 0),
        const Offset(58, 200),
        Paint()
          ..color = const Color(0xFFE7E1CF)
          ..strokeWidth = 3,
      );
    }
    canvas.drawPath(
      Path()
        ..moveTo(0, 92)
        ..cubicTo(30, 82, 60, 100, 100, 92)
        ..cubicTo(140, 84, 160, 76, 200, 88),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = gold ? 5 : 6
        ..strokeCap = StrokeCap.round
        ..color = gold ? const Color(0x8CFFFFFF) : const Color(0xFFB9D3D2),
    );
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = gold ? 0.9 : 1
      ..color = gold ? _ink.withValues(alpha: 0.22) : const Color(0xFFA9B79A);
    for (final lot in _lots) {
      canvas.drawPath(_poly(lot), outline);
    }
  }

  void _ppskg(Canvas canvas, bool gold) {
    const tapped = Color(0xFFA9CB86), untapped = Color(0xFFE7DDBF);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = gold ? _teal.withValues(alpha: 0.75) : const Color(0xFF6E8B62);
    final fills = gold
        ? const [0, 1, 4]
        : const [0, 1, 2, 3, 4, 5];
    for (final i in fills) {
      final path = _poly(_lots[i]);
      canvas.drawPath(
        path,
        Paint()
          ..color = gold
              ? _teal.withValues(alpha: 0.32)
              : i == selectedLot
              ? const Color(0xFFF0D998)
              : (i == 3 || i == 5 ? untapped : tapped),
      );
      canvas.drawPath(
        path,
        i == selectedLot && !gold
            ? (Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 2
                ..color = _goldDeep)
            : stroke,
      );
    }
    if (!gold && selectedLot == 1) {
      const c = Offset(114, 38);
      _ring(canvas, c, 7, _goldDeep, pulse.value);
      canvas.drawCircle(c, 5, Paint()..color = Colors.white);
      canvas.drawCircle(
        c,
        5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = _goldDeep,
      );
      canvas.drawCircle(c, 2, Paint()..color = _goldDeep);
    }
  }

  void _rpg(Canvas canvas, bool gold) {
    for (final (c, r, phase) in const [
      (Offset(44, 44), 20.0, 0.0),
      (Offset(120, 132), 26.0, 0.3),
      (Offset(170, 40), 14.0, 0.6),
    ]) {
      final s = 1 + 0.16 * math.sin(((pulse.value + phase) % 1) * 2 * math.pi);
      final rr = r * s;
      canvas.drawCircle(
        c,
        rr,
        Paint()
          ..shader = RadialGradient(
            colors: [
              _terracotta.withValues(alpha: gold ? 0.7 : 0.85),
              const Color(0xFFE08A3C).withValues(alpha: gold ? 0.2 : 0.35),
              const Color(0x00E08A3C),
            ],
            stops: const [0, 0.6, 1],
          ).createShader(Rect.fromCircle(center: c, radius: rr)),
      );
      if (!gold) canvas.drawCircle(c, 3, Paint()..color = _terracotta);
    }
    if (gold) return;
    for (final c in const [Offset(46, 136), Offset(168, 140)]) {
      canvas.drawCircle(c, 7, Paint()..color = Colors.white);
      canvas.drawCircle(
        c,
        7,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = _treated,
      );
      canvas.drawPath(
        Path()
          ..moveTo(c.dx - 3.5, c.dy)
          ..lineTo(c.dx - 1.1, c.dy + 2.4)
          ..lineTo(c.dx + 3.5, c.dy - 2.2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = _treated,
      );
    }
  }

  void _agronomi(Canvas canvas, bool gold) {
    final color = gold ? _leaf : _olive;
    if (!gold) {
      final dot = Paint()..color = _olive.withValues(alpha: 0.35);
      for (var k = 0; k < 36; k++) {
        canvas.drawCircle(
          Offset(18 + (k % 6) * 33.0, 18 + (k ~/ 6) * 33.0),
          1.5,
          dot,
        );
      }
    }
    // Dashed study plot.
    const plot = Rect.fromLTWH(92, 108, 58, 50);
    if (!gold) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(plot, const Radius.circular(3)),
        Paint()..color = _olive.withValues(alpha: 0.08),
      );
    }
    _dashedRect(
      canvas,
      plot,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = color.withValues(alpha: gold ? 0.7 : 1),
    );
    for (final (c, phase) in const [
      (Offset(40, 60), 0.0),
      (Offset(120, 132), 0.33),
      (Offset(164, 36), 0.66),
    ]) {
      _ring(canvas, c, 6, color, (pulse.value + phase) % 1);
      canvas.drawCircle(c, gold ? 3.5 : 4, Paint()..color = color);
    }
    canvas.drawCircle(const Offset(70, 150), 4, Paint()..color = Colors.white);
    canvas.drawCircle(
      const Offset(70, 150),
      4,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = color,
    );
  }

  /// A ring that grows and fades, for "live" markers.
  void _ring(Canvas canvas, Offset c, double r, Color color, double t) {
    canvas.drawCircle(
      c,
      r * (0.6 + 1.6 * t),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = color.withValues(alpha: 0.8 * (1 - t)),
    );
  }

  void _dashedRect(Canvas canvas, Rect r, Paint paint) {
    void line(Offset a, Offset b) {
      final len = (b - a).distance;
      final dir = (b - a) / len;
      for (var d = 0.0; d < len; d += 7) {
        canvas.drawLine(a + dir * d, a + dir * math.min(d + 4, len), paint);
      }
    }

    line(r.topLeft, r.topRight);
    line(r.topRight, r.bottomRight);
    line(r.bottomRight, r.bottomLeft);
    line(r.bottomLeft, r.topLeft);
  }

  @override
  bool shouldRepaint(MapLayerPainter old) =>
      old.layer != layer || old.look != look || old.sheet != sheet;
}

/// The tilt for a layer: perspective, lean back [tiltDeg], turn [turnDeg],
/// then lift [lift] logical pixels toward the viewer.
Matrix4 mapLayerMatrix({
  required double tiltDeg,
  required double turnDeg,
  double lift = 0,
  double perspective = 0.001,
}) => Matrix4.identity()
  ..setEntry(3, 2, perspective)
  ..rotateX(-tiltDeg * math.pi / 180)
  ..rotateZ(turnDeg * math.pi / 180)
  ..translateByDouble(0.0, 0.0, -lift, 1.0);

/// Where a point of a layer (relative to its centre) lands on screen,
/// relative to the centre of the layer's box.
Offset projectOnLayer(Matrix4 m, Offset p) {
  final s = m.storage;
  final x = s[0] * p.dx + s[4] * p.dy + s[12];
  final y = s[1] * p.dx + s[5] * p.dy + s[13];
  final w = s[3] * p.dx + s[7] * p.dy + s[15];
  return Offset(x / w, y / w);
}
