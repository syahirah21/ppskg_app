import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'officer_figure.dart';
import 'smartmap_look.dart';

/// The welcome screen after signing in (22-Nov-2026): the SmartMap logo on
/// brown, then a soft yellow card with "Log masuk berjaya", the officer's
/// name and a drawing of a RISDA officer giving a thumbs-up beside a rubber
/// tree with its latex cup. It stays a few seconds, or until Teruskan.
class LoginWelcome extends StatefulWidget {
  final String name;
  final VoidCallback onContinue;

  const LoginWelcome({super.key, required this.name, required this.onContinue});

  @override
  State<LoginWelcome> createState() => _LoginWelcomeState();
}

class _LoginWelcomeState extends State<LoginWelcome>
    with TickerProviderStateMixin {
  /// The card coming up and the drawing settling in.
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..forward();

  /// Repeating: the latex drop and the leaves.
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();

  @override
  void dispose() {
    _enter.dispose();
    _loop.dispose();
    super.dispose();
  }

  static const _dark = Color(0xFF2B1D10);
  static const _sheet = Color(0xFFFCF1D2);
  static const _ink = Color(0xFF3A2814);
  static const _soft = Color(0xFF7A6346);

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final card = CurvedAnimation(
      parent: _enter,
      curve: const Interval(0, 0.55, curve: Sm.ease),
    );
    return Material(
      color: _dark,
      child: FadeTransition(
        opacity: CurvedAnimation(
          parent: _enter,
          curve: const Interval(0, 0.25),
        ),
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.only(top: top + 18, bottom: 22),
              child: const SmLogo(width: 52),
            ),
            Expanded(
              child: SlideTransition(
                position: Tween(
                  begin: const Offset(0, 0.08),
                  end: Offset.zero,
                ).animate(card),
                child: Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: _sheet,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(32),
                    ),
                  ),
                  padding: EdgeInsets.fromLTRB(24, 30, 24, 20 + bottom),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Column(
                        children: [
                          Text(
                            'Log masuk berjaya',
                            textAlign: TextAlign.center,
                            style: Sm.round(size: 26, color: _ink),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            widget.name.isEmpty
                                ? 'Selamat datang.'
                                : 'Selamat datang, ${widget.name}.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: _ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Semua sedia. Mari mula kerja hari ini.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13, color: _soft),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Center(
                                child: AspectRatio(
                                  aspectRatio: 1,
                                  child: CustomPaint(
                                    painter: _WelcomeArt(
                                      enter: _enter,
                                      loop: _loop,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          SmGoldButton(
                            label: 'Teruskan',
                            width: math.min(
                              MediaQuery.sizeOf(context).width - 48,
                              460,
                            ),
                            onPressed: widget.onContinue,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The welcome drawing on a 300 x 300 grid: soft shapes behind, a rubber
/// tree on the right with its tapping cut, a latex drop running down into
/// the cup, and a RISDA officer (cap, clipboard) on the left raising a
/// thumbs-up.
class _WelcomeArt extends CustomPainter {
  final Animation<double> enter;
  final Animation<double> loop;

  _WelcomeArt({required this.enter, required this.loop})
    : super(repaint: Listenable.merge([enter, loop]));

  static const _brown = Color(0xFF3A2814);
  static const _gold = Color(0xFFF0CE7E);
  static const _leafDark = Color(0xFF7FA85E);
  static const _leaf = Color(0xFF9DC27A);
  static const _leafLight = Color(0xFFBCD99D);
  static const _bark = Color(0xFF8A6E4B);
  static const _barkDark = Color(0xFF6E5A44);

  double _seg(double a, double b) =>
      Curves.easeOutCubic.transform(((enter.value - a) / (b - a)).clamp(0, 1));

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height) / 300;
    canvas
      ..save()
      ..translate((size.width - 300 * s) / 2, (size.height - 300 * s) / 2)
      ..scale(s);

    final back = _seg(0.1, 0.6);
    final t = loop.value;

    // Soft shapes behind: a gold disc, a brown arc, a green half disc.
    canvas
      ..drawCircle(
        const Offset(150, 165),
        112 * (0.85 + 0.15 * back),
        Paint()..color = _gold.withValues(alpha: 0.45 * back),
      )
      ..drawArc(
        Rect.fromCircle(center: const Offset(150, 165), radius: 124),
        -math.pi * 0.42,
        math.pi * 0.62 * back,
        false,
        Paint()
          ..color = _brown.withValues(alpha: 0.18)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 14
          ..strokeCap = StrokeCap.round,
      )
      ..drawArc(
        Rect.fromCircle(center: const Offset(70, 262), radius: 58),
        math.pi,
        math.pi,
        true,
        Paint()..color = _leaf.withValues(alpha: 0.55 * back),
      );

    // Ground.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(160, 284), width: 240, height: 16),
      Paint()..color = _brown.withValues(alpha: 0.12),
    );

    _tree(canvas, _seg(0.2, 0.75), t);
    _officer(canvas, _seg(0.3, 0.8), _seg(0.6, 1.0));
    _sparkles(canvas, _seg(0.75, 1.0), t);
    canvas.restore();
  }

  void _tree(Canvas c, double k, double t) {
    if (k <= 0) return;
    c
      ..save()
      ..translate(0, (1 - k) * 18);
    final fade = Paint()..color = Colors.white.withValues(alpha: k);
    c.saveLayer(null, fade);

    // Trunk with a darker side.
    final trunk = RRect.fromRectAndRadius(
      const Rect.fromLTWH(196, 96, 28, 186),
      const Radius.circular(8),
    );
    c
      ..drawRRect(trunk, Paint()..color = _bark)
      ..drawRect(
        const Rect.fromLTWH(214, 100, 10, 180),
        Paint()..color = _barkDark.withValues(alpha: 0.5),
      );
    // Tapping cut: a sloping groove round the trunk, latex white.
    final cut = Paint()
      ..color = const Color(0xFFF6EEDC)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    c
      ..drawLine(const Offset(198, 196), const Offset(222, 182), cut)
      ..drawLine(
        const Offset(198, 204),
        const Offset(222, 190),
        cut..color = const Color(0xFFF6EEDC).withValues(alpha: 0.5),
      );
    // Spout and the cup hanging below it.
    c.drawLine(
      const Offset(199, 197),
      const Offset(196, 214),
      Paint()
        ..color = const Color(0xFFF6EEDC)
        ..strokeWidth = 2,
    );
    final cup = Path()
      ..moveTo(184, 216)
      ..lineTo(208, 216)
      ..lineTo(204, 234)
      ..lineTo(188, 234)
      ..close();
    c
      ..drawPath(cup, Paint()..color = const Color(0xFFD8D2C4))
      ..drawRect(
        const Rect.fromLTWH(186, 216, 20, 4),
        Paint()..color = Colors.white,
      )
      ..drawLine(
        const Offset(196, 206),
        const Offset(196, 216),
        Paint()
          ..color = const Color(0xFF8A7C68)
          ..strokeWidth = 1,
      );
    // A latex drop running down into the cup, over and over.
    final d = (t * 1.4) % 1;
    if (d < 0.8) {
      final y = 200 + (d / 0.8) * 16;
      c.drawCircle(
        Offset(197 - d * 1.5, y),
        2.2,
        Paint()..color = Colors.white,
      );
    }

    // Crown, swaying a little.
    final sway = math.sin(t * 2 * math.pi) * 1.6;
    for (final (dx, dy, r, color) in const [
      (-34.0, 78.0, 34.0, _leafDark),
      (30.0, 74.0, 36.0, _leafDark),
      (0.0, 50.0, 46.0, _leaf),
      (-26.0, 96.0, 28.0, _leaf),
      (28.0, 98.0, 28.0, _leaf),
      (-12.0, 38.0, 22.0, _leafLight),
      (14.0, 62.0, 16.0, _leafLight),
    ]) {
      c.drawCircle(Offset(210 + dx + sway, dy), r, Paint()..color = color);
    }
    c
      ..restore()
      ..restore();
  }

  /// [k]: the officer stepping in; [up]: the thumbs-up rising.
  void _officer(Canvas c, double k, double up) {
    if (k <= 0) return;
    c
      ..save()
      ..translate((1 - k) * -24, 0);
    c.saveLayer(null, Paint()..color = Colors.white.withValues(alpha: k));
    paintRisdaOfficer(
      c,
      upper: _lerp(math.pi * 0.42, -math.pi * 0.32, up),
      fore: _lerp(math.pi * 0.42, -math.pi * 0.32, up) - 0.9 * up,
      thumb: up,
    );
    c
      ..restore()
      ..restore();
  }

  void _sparkles(Canvas c, double k, double t) {
    if (k <= 0) return;
    for (final (p, r, phase) in const [
      (Offset(56, 92), 7.0, 0.0),
      (Offset(260, 150), 6.0, 0.33),
      (Offset(150, 52), 5.0, 0.66),
    ]) {
      final glow = 0.6 + 0.4 * math.sin((t + phase) * 2 * math.pi);
      final size = r * k * (0.9 + 0.1 * glow);
      final star = Path()
        ..moveTo(p.dx, p.dy - size)
        ..quadraticBezierTo(p.dx, p.dy, p.dx + size, p.dy)
        ..quadraticBezierTo(p.dx, p.dy, p.dx, p.dy + size)
        ..quadraticBezierTo(p.dx, p.dy, p.dx - size, p.dy)
        ..quadraticBezierTo(p.dx, p.dy, p.dx, p.dy - size)
        ..close();
      c.drawPath(
        star,
        Paint()..color = const Color(0xFFE6B64A).withValues(alpha: k * glow),
      );
    }
  }

  static double _lerp(double a, double b, double k) => a + (b - a) * k;

  @override
  bool shouldRepaint(_WelcomeArt old) => false;
}
