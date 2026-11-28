import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import '../hos_smartmap.dart' show kNunito;

import 'malaysia_dots.dart';

/// The gold dotted map of Malaysia (as on the SmartMap website) with a brown
/// location pin that flies in an arc from negeri to negeri, leaving a dotted
/// trail, and shows the negeri's name when it lands. Used behind the logo
/// on Log masuk.
///
/// Sized by [width]; the height follows the map (915 x 400).
class MalaysiaMap extends StatefulWidget {
  final double width;

  /// Keeps the negeri label this far inside each side (more when the map
  /// is wider than the screen).
  final double labelInset;

  const MalaysiaMap({super.key, required this.width, this.labelInset = 4});

  static const dotColor = Color(0xFFC8952A);
  static const pinColor = Color(0xFF5A3A14);
  static const labelColor = Color(0xFF4A3216);
  static const labelText = Color(0xFFF6D98A);

  @override
  State<MalaysiaMap> createState() => _MalaysiaMapState();
}

class _MalaysiaMapState extends State<MalaysiaMap>
    with TickerProviderStateMixin {
  late final AnimationController _fly = AnimationController(vsync: this);
  late final AnimationController _land = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  /// The negeri the pin is flying from (or resting at).
  int _from = 0;
  bool _landed = true;
  Timer? _next;

  @override
  void initState() {
    super.initState();
    _fade.value = 1; // no trail before the first flight
    _land.forward();
    _next = Timer(const Duration(milliseconds: 1800), _flyOn);
  }

  @override
  void dispose() {
    _next?.cancel();
    _fly.dispose();
    _land.dispose();
    _fade.dispose();
    super.dispose();
  }

  Future<void> _flyOn() async {
    if (!mounted) return;
    final a = malaysiaNegeri[_from];
    final b = malaysiaNegeri[(_from + 1) % malaysiaNegeri.length];
    final d = math.sqrt(math.pow(b.$2 - a.$2, 2) + math.pow(b.$3 - a.$3, 2));
    final calm = MediaQuery.of(context).disableAnimations;
    setState(() => _landed = false);
    _fade.value = 0;
    _fly.duration = Duration(
      milliseconds: calm ? 1 : math.min(2000, 900 + d * 1.6).round(),
    );
    await _fly.forward(from: 0);
    if (!mounted) return;
    setState(() {
      _from = (_from + 1) % malaysiaNegeri.length;
      _landed = true;
    });
    _fly.value = 0;
    _land.forward(from: 0);
    _fade.forward(from: 0);
    _next = Timer(const Duration(milliseconds: 2200), _flyOn);
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.width;
    final s = w / malaysiaBox.$1;
    final h = malaysiaBox.$2 * s;
    final here = malaysiaNegeri[_from];

    // The name above the pin, kept inside the map's width.
    final style = const TextStyle(
      fontFamily: kNunito,
      fontSize: 11,
      fontWeight: FontWeight.w800,
      color: MalaysiaMap.labelText,
    );
    final tp = TextPainter(
      text: TextSpan(text: here.$1, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    final lw = tp.width + 18;
    final lx = (here.$2 * s - lw / 2).clamp(
      widget.labelInset,
      w - lw - widget.labelInset,
    );
    final ly = here.$3 * s - 36 - 24;

    return SizedBox(
      width: w,
      height: h,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // The dots never change: painted once.
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(painter: _DotsPainter(s, 0.8)),
            ),
          ),
          Positioned.fill(
            child: CustomPaint(
              painter: _PinPainter(
                scale: s,
                from: _from,
                fly: _fly,
                land: _land,
                fade: _fade,
              ),
            ),
          ),
          Positioned(
            left: lx,
            top: ly,
            child: AnimatedOpacity(
              opacity: _landed ? 1 : 0,
              duration: const Duration(milliseconds: 300),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: MalaysiaMap.labelColor,
                  borderRadius: BorderRadius.circular(9),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x553A2814),
                      blurRadius: 12,
                      offset: Offset(0, 5),
                      spreadRadius: -5,
                    ),
                  ],
                ),
                child: Text(here.$1, style: style),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Just the gold dots of Malaysia, without the pin (behind the Pengenalan
/// map). [opacity] scales every dot.
class MalaysiaDots extends StatelessWidget {
  final double width;
  final double opacity;

  const MalaysiaDots({super.key, required this.width, this.opacity = 0.8});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: width * malaysiaBox.$2 / malaysiaBox.$1,
    child: RepaintBoundary(
      child: CustomPaint(
        painter: _DotsPainter(width / malaysiaBox.$1, opacity),
      ),
    ),
  );
}

class _DotsPainter extends CustomPainter {
  final double s;
  final double opacity;

  _DotsPainter(this.s, this.opacity);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (var i = 0; i < malaysiaDots.length; i += 4) {
      paint.color = MalaysiaMap.dotColor.withValues(
        alpha: malaysiaDots[i + 3] * opacity,
      );
      canvas.drawCircle(
        Offset(malaysiaDots[i] * s, malaysiaDots[i + 1] * s),
        math.max(1.0, malaysiaDots[i + 2] * s * 0.95),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DotsPainter old) => old.s != s || old.opacity != opacity;
}

/// The pin, its pulse ring after landing and the dotted trail behind it.
class _PinPainter extends CustomPainter {
  final double scale;
  final int from;
  final Animation<double> fly;
  final Animation<double> land;
  final Animation<double> fade;

  _PinPainter({
    required this.scale,
    required this.from,
    required this.fly,
    required this.land,
    required this.fade,
  }) : super(repaint: Listenable.merge([fly, land, fade]));

  static double _ease(double t) =>
      t < 0.5 ? 4 * t * t * t : 1 - math.pow(-2 * t + 2, 3) / 2;

  @override
  void paint(Canvas canvas, Size size) {
    final s = scale;
    final a = malaysiaNegeri[from];
    final b = malaysiaNegeri[(from + 1) % malaysiaNegeri.length];
    final pa = Offset(a.$2 * s, a.$3 * s);
    final pb = Offset(b.$2 * s, b.$3 * s);
    final d = (pb - pa).distance / s;
    final c = Offset(
      (pa.dx + pb.dx) / 2,
      math.min(pa.dy, pb.dy) - math.min(150, 40 + d * 0.3) * s,
    );
    final u = _ease(fly.value);
    // The part of the arc flown so far (the curve split at u).
    final q = Offset.lerp(pa, c, u)!;
    final p = Offset(
      (1 - u) * (1 - u) * pa.dx + 2 * (1 - u) * u * c.dx + u * u * pb.dx,
      (1 - u) * (1 - u) * pa.dy + 2 * (1 - u) * u * c.dy + u * u * pb.dy,
    );

    // Dotted trail: while flying, then fading out after landing at the
    // previous negeri (from has already moved on, so draw the last arc).
    final flying = fly.value > 0;
    final trailAlpha = flying ? 1.0 : 1 - fade.value;
    if (trailAlpha > 0) {
      final Path arc;
      if (flying) {
        arc = Path()
          ..moveTo(pa.dx, pa.dy)
          ..quadraticBezierTo(q.dx, q.dy, p.dx, p.dy);
      } else {
        final prev =
            malaysiaNegeri[(from - 1 + malaysiaNegeri.length) %
                malaysiaNegeri.length];
        final pp = Offset(prev.$2 * s, prev.$3 * s);
        final dd = (pa - pp).distance / s;
        final cc = Offset(
          (pp.dx + pa.dx) / 2,
          math.min(pp.dy, pa.dy) - math.min(150, 40 + dd * 0.3) * s,
        );
        arc = Path()
          ..moveTo(pp.dx, pp.dy)
          ..quadraticBezierTo(cc.dx, cc.dy, pa.dx, pa.dy);
      }
      final dot = Paint()
        ..color = MalaysiaMap.pinColor.withValues(alpha: 0.75 * trailAlpha);
      for (final ui.PathMetric m in arc.computeMetrics()) {
        for (var t = 0.0; t < m.length; t += 7) {
          final at = m.getTangentForOffset(t);
          if (at != null) canvas.drawCircle(at.position, 1.4, dot);
        }
      }
    }

    final tip = flying ? p : pa;

    // Pulse ring at the tip after landing.
    if (!flying && land.value < 1) {
      for (final delay in [0.0, 0.5]) {
        final t = ((land.value - delay) / 0.5).clamp(0.0, 1.0);
        if (t <= 0 || t >= 1) continue;
        final k = 0.6 + 2.4 * t;
        canvas.drawOval(
          Rect.fromCenter(center: tip, width: 12 * k, height: 6 * k),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = MalaysiaMap.pinColor.withValues(alpha: 0.9 * (1 - t)),
        );
      }
    }

    // The pin: a teardrop with its point on the spot.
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
    canvas.drawShadow(drop, const Color(0xFF3A2814), 2.5, false);
    canvas.drawPath(drop, Paint()..color = MalaysiaMap.pinColor);
    canvas.drawCircle(
      const Offset(8, 7.7),
      3,
      Paint()..color = MalaysiaMap.labelText,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PinPainter old) => old.from != from || old.scale != scale;
}
