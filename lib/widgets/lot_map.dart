import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import '../hos_smartmap.dart' show kNunito;

import 'map_layers.dart';

/// The tilted square plot from Pengenalan (lots, river, the Agronomi study
/// plot with its pulsing sample points) for Log masuk. A location pin flies
/// from lot to lot leaving a dotted trail; the lot it lands on lights up
/// gold and its status shows above the pin. The plot sways gently.
class LotMap extends StatefulWidget {
  /// Width and height of the square plot before tilting.
  final double size;

  const LotMap({super.key, required this.size});

  static const pinColor = Color(0xFF5A3A14);
  static const labelColor = Color(0xFF4A3216);
  static const labelText = Color(0xFFF6D98A);

  @override
  State<LotMap> createState() => _LotMapState();
}

/// Lots the pin visits, in order, with what each shows when it lands.
const _stops = [
  (1, 'Lot 02 · Bertoreh'),
  (4, 'Lot 05 · Bertoreh'),
  (3, 'Lot 04 · Belum ditoreh'),
  (0, 'Lot 01 · Bertoreh'),
  (5, 'Lot 06 · Belum ditoreh'),
  (2, 'Lot 03 · Bertoreh'),
];

class _LotMapState extends State<LotMap> with TickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  )..repeat();
  late final AnimationController _sway = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  )..repeat(reverse: true);
  late final AnimationController _fly = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );
  late final AnimationController _land = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  int _at = 0;
  bool _landed = true;
  Timer? _next;

  @override
  void initState() {
    super.initState();
    _fade.value = 1;
    _land.forward();
    _next = Timer(const Duration(milliseconds: 1800), _flyOn);
  }

  @override
  void dispose() {
    _next?.cancel();
    for (final c in [_pulse, _sway, _fly, _land, _fade]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _flyOn() async {
    if (!mounted) return;
    final calm = MediaQuery.of(context).disableAnimations;
    setState(() => _landed = false);
    _fade.value = 0;
    if (calm) _fly.value = 1;
    await (calm ? Future<void>.value() : _fly.forward(from: 0));
    if (!mounted) return;
    setState(() {
      _at = (_at + 1) % _stops.length;
      _landed = true;
    });
    _fly.value = 0;
    _land.forward(from: 0);
    _fade.forward(from: 0);
    _next = Timer(const Duration(milliseconds: 2200), _flyOn);
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    // Room around the tilted plot for the pin and its label.
    final boxW = size * 1.45;
    final boxH = size * 1.05;
    return SizedBox(
      width: boxW,
      height: boxH,
      child: AnimatedBuilder(
        animation: Listenable.merge([_sway, _fly, _land, _fade]),
        builder: (context, _) {
          final turn = -38 + 8 * Curves.easeInOut.transform(_sway.value);
          final m = mapLayerMatrix(tiltDeg: 58, turnDeg: turn);
          final centre = Offset(boxW / 2, boxH / 2 + size * 0.04);
          Offset onScreen(int lot) =>
              centre +
              projectOnLayer(m, (mapLotCentres[lot] - const Offset(100, 100)) *
                  (size / 200));

          final from = _stops[_at].$1;
          final to = _stops[(_at + 1) % _stops.length].$1;
          final prev = _stops[(_at - 1 + _stops.length) % _stops.length].$1;
          // Gold on the lot the pin rests on; cross-fades while flying.
          final u = Curves.easeInOut.transform(_fly.value);

          final label = _stops[_at].$2;
          const style = TextStyle(
            fontFamily: kNunito,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: LotMap.labelText,
          );
          final tp = TextPainter(
            text: TextSpan(text: label, style: style),
            textDirection: TextDirection.ltr,
          )..layout();
          final here = onScreen(from);
          final lw = tp.width + 18;

          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: centre.dx - size / 2,
                top: centre.dy - size / 2,
                width: size,
                height: size,
                child: Transform(
                  alignment: Alignment.center,
                  transform: m,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      for (final layer in const [
                        MapLayer.base,
                        MapLayer.ppskg,
                        MapLayer.agronomi,
                      ])
                        CustomPaint(
                          painter: MapLayerPainter(
                            layer: layer,
                            look: MapLook.paper,
                            pulse: _pulse,
                            selectedLot: null,
                          ),
                        ),
                      CustomPaint(
                        painter: _ChosenLot(
                          from: from,
                          to: to,
                          t: _fly.value == 0 ? 0 : u,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned.fill(
                child: CustomPaint(
                  painter: _Pin(
                    a: onScreen(_fly.value > 0 ? from : prev),
                    b: onScreen(_fly.value > 0 ? to : from),
                    flying: _fly.value > 0,
                    u: u,
                    land: _land.value,
                    trail: _fly.value > 0 ? 1 : 1 - _fade.value,
                  ),
                ),
              ),
              Positioned(
                left: (here.dx - lw / 2).clamp(0.0, boxW - lw),
                top: here.dy - 29 - 30,
                child: AnimatedOpacity(
                  opacity: _landed ? 1 : 0,
                  duration: const Duration(milliseconds: 300),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: LotMap.labelColor,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: LotMap.labelText.withValues(alpha: 0.35),
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x66000000),
                          blurRadius: 12,
                          offset: Offset(0, 5),
                          spreadRadius: -5,
                        ),
                      ],
                    ),
                    child: Text(label, style: style),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Gold fill on the chosen lot, on the plot itself (inside its tilt).
class _ChosenLot extends CustomPainter {
  final int from;
  final int to;
  final double t;

  _ChosenLot({required this.from, required this.to, required this.t});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 200, size.height / 200);
    void lot(int i, double a) {
      if (a <= 0) return;
      final path = Path()..addPolygon(mapLots[i], true);
      canvas.drawPath(
        path,
        Paint()..color = const Color(0xFFF0D998).withValues(alpha: a),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xFFA9790F).withValues(alpha: a),
      );
    }

    lot(from, 1 - t);
    lot(to, t);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ChosenLot old) =>
      old.from != from || old.to != to || old.t != t;
}

/// The upright pin, its arc trail and the pulse ring after landing.
class _Pin extends CustomPainter {
  final Offset a;
  final Offset b;
  final bool flying;
  final double u;
  final double land;
  final double trail;

  _Pin({
    required this.a,
    required this.b,
    required this.flying,
    required this.u,
    required this.land,
    required this.trail,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(
      (a.dx + b.dx) / 2,
      math.min(a.dy, b.dy) - 26 - (b - a).distance * 0.25,
    );
    final uu = flying ? u : 1.0;
    final q = Offset.lerp(a, c, uu)!;
    final p = Offset(
      (1 - uu) * (1 - uu) * a.dx + 2 * (1 - uu) * uu * c.dx + uu * uu * b.dx,
      (1 - uu) * (1 - uu) * a.dy + 2 * (1 - uu) * uu * c.dy + uu * uu * b.dy,
    );

    if (trail > 0 && a != b) {
      final arc = Path()
        ..moveTo(a.dx, a.dy)
        ..quadraticBezierTo(q.dx, q.dy, p.dx, p.dy);
      final dot = Paint()
        ..color = const Color(0xFFF6D98A).withValues(alpha: 0.8 * trail);
      for (final ui.PathMetric m in arc.computeMetrics()) {
        for (var t = 0.0; t < m.length; t += 7) {
          final at = m.getTangentForOffset(t);
          if (at != null) canvas.drawCircle(at.position, 1.4, dot);
        }
      }
    }

    final tip = p;
    if (!flying && land < 1) {
      for (final delay in [0.0, 0.5]) {
        final t = ((land - delay) / 0.5).clamp(0.0, 1.0);
        if (t <= 0 || t >= 1) continue;
        final k = 0.6 + 2.4 * t;
        canvas.drawOval(
          Rect.fromCenter(center: tip, width: 12 * k, height: 6 * k),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = LotMap.pinColor.withValues(alpha: 0.9 * (1 - t)),
        );
      }
    }

    const pw = 22.0, ph = 29.0;
    canvas.save();
    canvas.translate(tip.dx - pw / 2, tip.dy - ph);
    canvas.scale(pw / 16, ph / 21);
    final drop = Path()
      ..moveTo(8, 0)
      ..cubicTo(3.6, 0, 0, 3.4, 0, 7.7)
      ..cubicTo(0, 13.2, 8, 21, 8, 21)
      ..cubicTo(8, 21, 16, 13.2, 16, 7.7)
      ..cubicTo(16, 3.4, 12.4, 0, 8, 0)
      ..close();
    canvas.drawShadow(drop, Colors.black, 2.5, false);
    canvas.drawPath(drop, Paint()..color = LotMap.pinColor);
    canvas.drawPath(
      drop,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = LotMap.labelText.withValues(alpha: 0.7),
    );
    canvas.drawCircle(
      const Offset(8, 7.7),
      3,
      Paint()..color = LotMap.labelText,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Pin old) => true;
}
