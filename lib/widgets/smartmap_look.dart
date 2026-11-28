import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../hos_smartmap.dart' show kNunito, aset;
import 'package:google_fonts/google_fonts.dart';

/// The look shared by the phone app's front screens (Mula, Log masuk and
/// Pilih Aplikasi): SmartMap's forest green, gold and cream, a serif for
/// headings, faint map contour lines and line-drawn app icons.
class Sm {
  Sm._();

  static const forest = Color(0xFF0E1C12);
  static const forest2 = Color(0xFF16291B);
  static const green = Color(0xFF24402B);
  static const gold = Color(0xFFE6B64A);
  static const goldSoft = Color(0xFFF0CE7E);
  static const goldDeep = Color(0xFFA9790F);
  static const goldTint = Color(0xFFFBF0D3);
  static const cream = Color(0xFFF6F2E7);
  static const sand = Color(0xFFE9E4D4);
  static const line = Color(0xFFE3DDCB);
  static const ink = Color(0xFF17210F);
  static const muted = Color(0xFF6B7064);

  static const olive = Color(0xFF3B4A2E);
  static const fieldFill = Color(0xFFFAF7EE);
  static const error = Color(0xFFC2571A);

  /// Log masuk's header, the brown of the RISDA badge.
  static const brownGradient = LinearGradient(
    begin: Alignment(-0.3, -1),
    end: Alignment(0.3, 1),
    colors: [Color(0xFF4A3A26), Color(0xFF2B2219), Color(0xFF1E1711)],
    stops: [0, 0.6, 1],
  );

  static const headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [green, forest2, forest],
    stops: [0, 0.55, 1],
  );

  static const ease = Cubic(0.2, 0.8, 0.2, 1);

  // Gold-first look (onboarding and Log masuk, 15-Nov-2026): gold leads,
  // green stays as the second colour.
  static const paper = Color(0xFFFBF9F3);
  static const ok = Color(0xFF2F7A3D);
  static const okTint = Color(0xFFE5F1E2);
  static const rpg = Color(0xFFC2571A);
  static const agronomi = Color(0xFF5E7A3A);

  // Second colours beside gold (15-Nov-2026), so the front screens aren't
  // all yellow: teal for SmartMap/PPSKG accents and links, terracotta for
  // RPG ([rpg]), leaf green for Agronomi.
  static const teal = Color(0xFF1F6B6E);
  static const tealDeep = Color(0xFF134C4F);
  static const tealTint = Color(0xFFE3F0EE);
  static const leaf = Color(0xFF3E7A2E);

  /// Main buttons.
  static const goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF5D889), Color(0xFFE8B547), Color(0xFFD79E2C)],
    stops: [0, 0.55, 1],
  );

  /// The gold Log masuk scene.
  static const goldScene = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFF3D07A), Color(0xFFE2AA3C)],
  );

  /// Calm in-and-out easing, no overshoot.
  static const easeInOut = Cubic(0.65, 0, 0.35, 1);

  /// Rounded heading text (Nunito), for Pengenalan and Log masuk.
  static TextStyle round({
    double size = 32,
    Color color = forest,
    FontWeight weight = FontWeight.w800,
  }) => TextStyle(
    fontFamily: kNunito,
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: 1.1,
    letterSpacing: -0.01 * size,
  );

  /// [base] with Nunito (bundled in assets/fonts) for all its text: the
  /// rounded look of Pengenalan and Log masuk.
  static ThemeData front(ThemeData base) {
    const family = kNunito;
    return base.copyWith(
      textTheme: base.textTheme.apply(fontFamily: family),
      primaryTextTheme: base.primaryTextTheme.apply(fontFamily: family),
    );
  }

  /// Serif heading text.
  static TextStyle serif({
    double size = 32,
    Color color = forest,
    FontWeight weight = FontWeight.w700,
  }) => GoogleFonts.petrona(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: 1.06,
    letterSpacing: -0.02 * size,
  );
}

/// The RISDA SmartMap logo (emblem and curved words).
class SmLogo extends StatelessWidget {
  final double width;

  const SmLogo({super.key, required this.width});

  @override
  Widget build(BuildContext context) => Image.asset(
    aset('assets/images/smartmap_logo.png'),
    width: width,
    height: width * 859 / 742,
    semanticLabel: 'Logo RISDA SmartMap',
  );
}

/// Logo with "SmartMap" and "RISDA" beside it, for the top of the front
/// screens.
class SmBrand extends StatelessWidget {
  /// Light words, for a dark background.
  final bool onDark;

  const SmBrand({super.key, this.onDark = false});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const SmLogo(width: 32),
      const SizedBox(width: 10),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'SmartMap',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: onDark ? const Color(0xFFF6EEDC) : Sm.ink,
            ),
          ),
          Text(
            'RISDA',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
              color: (onDark ? const Color(0xFFF6EEDC) : Sm.ink).withValues(
                alpha: 0.58,
              ),
            ),
          ),
        ],
      ),
    ],
  );
}

/// The gold gradient button: dark text and arrow, a soft shine passing over
/// it while it can be pressed (when [shine]), and a round spinner while
/// [loading].
class SmGoldButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final bool arrow;
  final bool shine;

  /// Full width; the button shrinks to a 52px circle while [loading].
  /// Null sizes it to its label.
  final double? width;

  const SmGoldButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.arrow = true,
    this.shine = false,
    this.width,
  });

  @override
  State<SmGoldButton> createState() => _SmGoldButtonState();
}

class _SmGoldButtonState extends State<SmGoldButton>
    with SingleTickerProviderStateMixin {
  bool _down = false;
  late final AnimationController _shine = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );

  bool get _enabled => widget.onPressed != null && !widget.loading;

  @override
  void initState() {
    super.initState();
    _syncShine();
  }

  @override
  void didUpdateWidget(SmGoldButton old) {
    super.didUpdateWidget(old);
    _syncShine();
  }

  void _syncShine() {
    if (_enabled && widget.shine) {
      if (!_shine.isAnimating) _shine.repeat();
    } else {
      _shine
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _shine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loading = widget.loading;
    final radius = BorderRadius.circular(loading ? 26 : 14);
    return AnimatedOpacity(
      opacity: widget.onPressed == null && !loading ? 0.45 : 1,
      duration: const Duration(milliseconds: 250),
      child: AnimatedScale(
        scale: _down ? 0.97 : 1,
        duration: const Duration(milliseconds: 120),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 450),
          curve: Sm.ease,
          width: widget.width == null ? null : (loading ? 52 : widget.width),
          height: 52,
          decoration: BoxDecoration(
            gradient: Sm.goldGradient,
            borderRadius: radius,
            boxShadow: [
              if (widget.onPressed != null || loading)
                const BoxShadow(
                  color: Color(0xBFA9790F),
                  blurRadius: 26,
                  offset: Offset(0, 14),
                  spreadRadius: -14,
                ),
            ],
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: radius,
              onTap: _enabled ? widget.onPressed : null,
              onHighlightChanged: (v) => setState(() => _down = v),
              splashColor: Colors.white.withValues(alpha: 0.25),
              child: ClipRRect(
                borderRadius: radius,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: AnimatedBuilder(
                        animation: _shine,
                        builder: (context, _) {
                          final t = (_shine.value / 0.55).clamp(0.0, 1.0);
                          if (t <= 0 || t >= 1) return const SizedBox.shrink();
                          return FractionalTranslation(
                            translation: Offset(-0.5 + 1.6 * t, 0),
                            child: FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: 0.4,
                              child: Transform(
                                transform: Matrix4.skewX(-0.35),
                                child: const DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Color(0x00FFFFFF),
                                        Color(0x80FFFFFF),
                                        Color(0x00FFFFFF),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 180),
                      child: loading
                          ? const SizedBox(
                              key: ValueKey('spin'),
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Sm.forest,
                              ),
                            )
                          : Padding(
                              key: const ValueKey('label'),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    widget.label,
                                    maxLines: 1,
                                    softWrap: false,
                                    style: const TextStyle(
                                      color: Sm.forest,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (widget.arrow) ...[
                                    const SizedBox(width: 10),
                                    const Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 18,
                                      color: Sm.forest,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The greeting for the time of day.
String smSalam(DateTime t) => t.hour < 12
    ? 'Selamat pagi'
    : t.hour < 14
    ? 'Selamat tengah hari'
    : t.hour < 19
    ? 'Selamat petang'
    : 'Selamat malam';

/// Fades and slides a widget up into place after [delay], once.
class SmRise extends StatefulWidget {
  final Duration delay;
  final double distance;
  final Widget child;

  const SmRise({
    super.key,
    this.delay = Duration.zero,
    this.distance = 16,
    required this.child,
  });

  @override
  State<SmRise> createState() => _SmRiseState();
}

class _SmRiseState extends State<SmRise> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  late final Animation<double> _t = CurvedAnimation(parent: _c, curve: Sm.ease);

  @override
  void initState() {
    super.initState();
    Future.delayed(widget.delay, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _t,
    builder: (context, child) => Opacity(
      opacity: _t.value,
      child: Transform.translate(
        offset: Offset(0, (1 - _t.value) * widget.distance),
        child: child,
      ),
    ),
    child: widget.child,
  );
}

/// Map contour lines that turn very slowly; a quiet background pattern.
class SmContour extends StatefulWidget {
  final double size;
  final Color color;

  const SmContour({super.key, required this.size, required this.color});

  @override
  State<SmContour> createState() => _SmContourState();
}

class _SmContourState extends State<SmContour>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 40),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RotationTransition(
      turns: _c,
      child: CustomPaint(
        size: Size.square(widget.size),
        painter: _ContourPainter(widget.color),
      ),
    ),
  );
}

class _ContourPainter extends CustomPainter {
  final Color color;

  _ContourPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    final c = Offset(size.width / 2, size.height / 2);
    // Rings drawn as wobbly loops, a little off-centre like real contours.
    for (final (r, shift) in const [
      (0.46, 0.0),
      (0.36, 0.02),
      (0.26, 0.035),
      (0.16, 0.05),
      (0.07, 0.06),
    ]) {
      final path = Path();
      for (var i = 0; i <= 72; i++) {
        final a = i / 72 * 2 * math.pi;
        final k = 1 + 0.07 * math.sin(2 * a + 0.6) + 0.04 * math.cos(3 * a);
        final p = Offset(
          c.dx + size.width * (r * k * math.cos(a) - shift),
          c.dy + size.height * (r * k * math.sin(a) + shift),
        );
        i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path..close(), paint);
    }
  }

  @override
  bool shouldRepaint(_ContourPainter old) => old.color != color;
}

/// The line-drawn app icons.
enum SmIcon { ppskg, rpg, agronomi }

class SmAppIcon extends StatelessWidget {
  final SmIcon icon;
  final double size;
  final Color color;

  const SmAppIcon(this.icon, {super.key, this.size = 40, required this.color});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _IconPainter(icon, color));
}

class _IconPainter extends CustomPainter {
  final SmIcon icon;
  final Color color;

  _IconPainter(this.icon, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on a 64 x 64 grid.
    canvas.scale(size.width / 64);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = color;

    Path leaf(double x, double y, List<double> a, List<double> b) => Path()
      ..moveTo(x, y)
      ..cubicTo(a[0], a[1], a[2], a[3], a[4], a[5])
      ..cubicTo(b[0], b[1], b[2], b[3], x, y);

    switch (icon) {
      case SmIcon.ppskg:
        // Rubber stem with leaves and a latex drop.
        canvas.drawLine(const Offset(28, 58), const Offset(28, 10), stroke);
        canvas.drawPath(
          leaf(28, 22, [19, 22, 14, 17, 14, 10], [22, 10, 28, 14]),
          stroke,
        );
        canvas.drawPath(
          leaf(28, 34, [37, 34, 42, 29, 42, 22], [34, 22, 28, 26]),
          stroke,
        );
        canvas.drawPath(
          leaf(28, 46, [19, 46, 14, 41, 14, 34], [22, 34, 28, 38]),
          stroke,
        );
        final drop = Path()
          ..moveTo(46, 38)
          ..cubicTo(46, 42, 50, 45, 50, 49)
          ..arcToPoint(const Offset(42, 49), radius: const Radius.circular(4))
          ..cubicTo(42, 45, 46, 42, 46, 38)
          ..close();
        canvas.drawPath(drop, Paint()..color = color.withValues(alpha: 0.25));
        canvas.drawPath(drop, stroke);
      case SmIcon.rpg:
        // A seedling being replanted.
        canvas.drawLine(const Offset(10, 52), const Offset(54, 52), stroke);
        canvas.drawLine(const Offset(32, 52), const Offset(32, 30), stroke);
        canvas.drawPath(
          leaf(32, 36, [23, 36, 18, 30, 18, 23], [26, 23, 32, 28]),
          stroke,
        );
        canvas.drawPath(
          leaf(32, 30, [40, 30, 45, 25, 45, 18], [38, 18, 32, 22]),
          stroke,
        );
        canvas.drawPath(
          Path()
            ..moveTo(18, 52)
            ..cubicTo(18, 48, 20, 45, 23, 45)
            ..moveTo(46, 52)
            ..cubicTo(46, 48, 44, 45, 41, 45),
          stroke,
        );
      case SmIcon.agronomi:
        // Layers of soil with a sprout.
        canvas.drawRRect(
          RRect.fromLTRBR(10, 34, 54, 54, const Radius.circular(5)),
          stroke,
        );
        canvas.drawLine(const Offset(10, 44), const Offset(54, 44), stroke);
        canvas.drawCircle(const Offset(20, 49), 1.4, fill);
        canvas.drawCircle(const Offset(40, 39), 1.4, fill);
        canvas.drawLine(const Offset(32, 34), const Offset(32, 18), stroke);
        canvas.drawPath(
          leaf(32, 24, [26, 24, 23, 20, 23, 16], [28, 16, 32, 19]),
          stroke,
        );
        canvas.drawPath(
          leaf(32, 22, [38, 22, 41, 18, 41, 14], [36, 14, 32, 17]),
          stroke,
        );
    }
  }

  @override
  bool shouldRepaint(_IconPainter old) =>
      old.icon != icon || old.color != color;
}

/// The dark pill button used on the front screens, with a spinner while
/// [loading].
class SmButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  const SmButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });

  @override
  State<SmButton> createState() => _SmButtonState();
}

class _SmButtonState extends State<SmButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null && !widget.loading;
    return AnimatedScale(
      scale: _down ? 0.97 : 1,
      duration: const Duration(milliseconds: 120),
      child: Material(
        color: Sm.forest,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? widget.onPressed : null,
          onHighlightChanged: (v) => setState(() => _down = v),
          splashColor: Sm.gold.withValues(alpha: 0.2),
          child: SizedBox(
            height: 50,
            child: Center(
              child: widget.loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Sm.goldSoft,
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.label,
                          style: const TextStyle(
                            color: Sm.goldSoft,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          size: 18,
                          color: Sm.goldSoft,
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A gentle up-and-down drift for a floating tile; [phase] staggers tiles.
class SmFloat extends StatefulWidget {
  final double phase;
  final double distance;
  final Widget child;

  const SmFloat({
    super.key,
    this.phase = 0,
    this.distance = 6,
    required this.child,
  });

  @override
  State<SmFloat> createState() => _SmFloatState();
}

class _SmFloatState extends State<SmFloat> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, child) => Transform.translate(
      offset: Offset(
        0,
        math.sin((_c.value + widget.phase) * 2 * math.pi) * widget.distance / 2,
      ),
      child: child,
    ),
    child: widget.child,
  );
}

/// The waving hand in a greeting; waves twice, then rests.
class SmWave extends StatefulWidget {
  final double size;

  const SmWave({super.key, this.size = 15});

  @override
  State<SmWave> createState() => _SmWaveState();
}

class _SmWaveState extends State<SmWave> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 700), () async {
      for (var i = 0; i < 2 && mounted; i++) {
        await _c.forward(from: 0);
      }
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, child) => Transform.rotate(
      angle: math.sin(_c.value * 4 * math.pi) * 0.28 * (1 - _c.value),
      alignment: const Alignment(0.4, 0.6),
      child: child,
    ),
    child: Text('👋', style: TextStyle(fontSize: widget.size)),
  );
}
