import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../hos_smartmap.dart' show kNunito;

/// The Log masuk scene (22-Nov-2026, design B): Malaysia drawn in glowing
/// gold dots, a light sweeping across it, signals travelling from RISDA HQ
/// to estates in each state, and a status line underneath. A finger on the
/// map lights the dots near it; a tap sends a pulse through the dots.
class LoginDotMap extends StatefulWidget {
  /// Shown above the map (the logo).
  final Widget header;

  /// While the keyboard is open: the status line hides so the map gets
  /// the room.
  final bool compact;

  const LoginDotMap({super.key, required this.header, this.compact = false});

  @override
  State<LoginDotMap> createState() => _LoginDotMapState();
}

class _LoginDotMapState extends State<LoginDotMap>
    with SingleTickerProviderStateMixin {
  final _scene = _MapScene();
  final _canvasKey = GlobalKey();
  late final Ticker _ticker;
  late final Timer _statusTimer;
  Duration _last = Duration.zero;
  int _status = 0;

  static const _statuses = [
    'Menyegerak peta lot…',
    'Semenanjung · Sabah · Sarawak',
    'Peta pintar pekebun kecil',
  ];

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((now) {
      final dt = ((now - _last).inMicroseconds / 1e6).clamp(0.0, 1 / 30);
      _last = now;
      _scene.step(dt);
    })..start();
    _statusTimer = Timer.periodic(const Duration(milliseconds: 3200), (_) {
      if (mounted) setState(() => _status = (_status + 1) % _statuses.length);
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    _statusTimer.cancel();
    _scene.dispose();
    super.dispose();
  }

  Offset? _local(Offset global) {
    final box = _canvasKey.currentContext?.findRenderObject() as RenderBox?;
    return box?.globalToLocal(global);
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.opaque,
    onPointerDown: (e) => _scene.down(_local(e.position)),
    onPointerMove: (e) => _scene.finger = _local(e.position),
    onPointerUp: (_) => _scene.finger = null,
    onPointerCancel: (_) => _scene.finger = null,
    child: Column(
      children: [
        widget.header,
        Expanded(
          child: RepaintBoundary(
            child: CustomPaint(
              key: _canvasKey,
              size: Size.infinite,
              painter: _MapPainter(_scene),
            ),
          ),
        ),
        if (!widget.compact)
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 700),
            // The old line fades out before the new one fades in.
            switchInCurve: const Interval(0.5, 1),
            switchOutCurve: const Interval(0.5, 1),
            child: Text(
              _statuses[_status].toUpperCase(),
              key: ValueKey(_status),
              style: const TextStyle(
                fontFamily: kNunito,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 2.4,
                color: Color(0xFFF0CE7E),
              ),
            ),
          ),
      ],
    ),
  );
}

/// Time, the finger, the taps and the travelling signals.
class _MapScene extends ChangeNotifier {
  double t = 0;
  Offset? _finger;
  Offset? lastFinger; // stays after lifting, while the light fades
  Offset? get finger => _finger;
  set finger(Offset? p) {
    _finger = p;
    if (p != null) lastFinger = p;
  }

  double near = 0; // 0..1, the finger's light easing in and out
  final taps = <(Offset, double)>[];
  final arcs = <(int, double)>[]; // site index, start time
  double _nextArc = 0.4;
  final _rand = math.Random(7);

  void down(Offset? p) {
    if (p == null) return;
    finger = p;
    taps.add((p, t));
    if (taps.length > 4) taps.removeAt(0);
  }

  void step(double dt) {
    t += dt;
    near += ((finger != null ? 1.0 : 0.0) - near) * math.min(1, dt * 6);
    taps.removeWhere((p) => t - p.$2 > 1.8);
    if (t > _nextArc) {
      arcs.add((_rand.nextInt(_MapPainter.sites.length), t));
      if (arcs.length > 7) arcs.removeAt(0);
      _nextArc = t + 0.7;
    }
    notifyListeners();
  }
}

class _MapPainter extends CustomPainter {
  final _MapScene s;

  _MapPainter(this.s) : super(repaint: s);

  static const _gold = Color(0xFFF0CE7E);

  // Simplified outlines, as (longitude, latitude).
  static const _peninsula = [
    (100.15, 6.7),
    (101.1, 6.25),
    (101.8, 5.75),
    (102.1, 6.2),
    (102.5, 6.0),
    (103.1, 5.4),
    (103.45, 4.7),
    (103.45, 3.9),
    (103.45, 3.4),
    (103.85, 2.6),
    (104.25, 1.6),
    (104.0, 1.35),
    (103.5, 1.3),
    (103.3, 1.6),
    (102.6, 2.0),
    (102.2, 2.2),
    (101.85, 2.45),
    (101.3, 2.9),
    (100.95, 3.6),
    (100.6, 4.2),
    (100.35, 4.9),
    (100.3, 5.6),
    (100.35, 6.2),
  ];
  static const _borneo = [
    (109.65, 2.05),
    (109.65, 1.6),
    (110.5, 1.0),
    (111.2, 1.05),
    (112.0, 1.45),
    (113.0, 1.2),
    (114.0, 1.5),
    (114.6, 2.2),
    (115.1, 2.8),
    (115.5, 3.9),
    (115.6, 4.3),
    (116.1, 4.35),
    (117.0, 4.3),
    (117.6, 4.2),
    (118.4, 4.5),
    (118.9, 5.0),
    (119.2, 5.3),
    (118.3, 5.9),
    (117.9, 6.5),
    (117.2, 7.0),
    (116.7, 6.8),
    (116.1, 6.1),
    (115.6, 5.4),
    (115.2, 5.0),
    (114.6, 4.6),
    (114.0, 4.6),
    (113.3, 3.6),
    (112.0, 2.9),
    (111.3, 2.6),
    (111.0, 1.9),
    (110.4, 1.75),
  ];

  /// Estates the signals travel to, one or two per state.
  static const sites = [
    (102.25, 6.1),
    (100.4, 6.3),
    (100.5, 5.4),
    (101.1, 4.6),
    (103.1, 5.3),
    (103.3, 3.8),
    (102.3, 2.6),
    (103.4, 1.8),
    (101.9, 2.8),
    (110.4, 1.6),
    (111.9, 2.3),
    (113.1, 3.2),
    (116.1, 5.9),
    (118.1, 5.8),
    (117.8, 4.4),
  ];
  static const _hq = (101.7, 3.1);

  static const _lon0 = 99.6, _lon1 = 119.6, _lat0 = 0.9, _lat1 = 7.4;

  /// Borneo is drawn this many degrees closer, so the map can be bigger.
  static const _gap = 3.6;
  static const _shownW = _lon1 - _gap - _lon0;

  // Dots are worked out once per size.
  static Size? _dotsFor;
  static List<(Offset, double)> _dots = const [];
  static late double _k;
  static late Offset _origin;

  static bool _inside(double x, double y, List<(double, double)> poly) {
    var c = false;
    for (var i = 0, j = poly.length - 1; i < poly.length; j = i++) {
      final (xi, yi) = poly[i];
      final (xj, yj) = poly[j];
      if ((yi > y) != (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi) {
        c = !c;
      }
    }
    return c;
  }

  Offset _p((double, double) ll) {
    final lon = ll.$1 > 108 ? ll.$1 - _gap : ll.$1;
    return _origin + Offset((lon - _lon0) * _k, -(ll.$2 - _lat0) * _k * 1.05);
  }

  void _layout(Size size) {
    if (_dotsFor == size) return;
    _dotsFor = size;
    // Fit the map to the width, or the height if that is tighter.
    _k = math.min(
      (size.width - 28) / _shownW,
      size.height * 0.92 / ((_lat1 - _lat0) * 1.05),
    );
    final mapW = _shownW * _k, mapH = (_lat1 - _lat0) * _k * 1.05;
    _origin = Offset((size.width - mapW) / 2, (size.height + mapH) / 2);
    final step = 3.4 / _k; // a dot every 3.4 px
    final rand = math.Random(3);
    final dots = <(Offset, double)>[];
    for (var lon = _lon0; lon < _lon1; lon += step) {
      for (var lat = _lat0; lat < _lat1; lat += step) {
        if (_inside(lon, lat, _peninsula) || _inside(lon, lat, _borneo)) {
          dots.add((_p((lon, lat)), rand.nextDouble() * 6.28));
        }
      }
    }
    _dots = dots;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    _layout(size);
    final t = s.t;

    // Faint grid of longitude and latitude lines.
    final grid = Paint()
      ..color = _gold.withValues(alpha: 0.06)
      ..strokeWidth = 1;
    final top = _p((0, _lat1)).dy - 10, bottom = _origin.dy + 10;
    for (var lon = 100.0; lon <= _lon0 + _shownW; lon += 2) {
      final x = _origin.dx + (lon - _lon0) * _k;
      canvas.drawLine(Offset(x, top), Offset(x, bottom), grid);
    }
    for (var lat = 1.0; lat <= 7; lat += 2) {
      final y = _p((0, lat)).dy;
      canvas.drawLine(Offset(10, y), Offset(size.width - 10, y), grid);
    }

    // The dots, sorted into a few brightness levels and drawn together.
    const levels = 8;
    final buckets = List.generate(levels, (_) => <Offset>[]);
    final scan = ((t * 0.12) % 1.3) * size.width * 1.1 - 40;
    final f = s.lastFinger;
    for (final (d, phase) in _dots) {
      var a = 0.32 + 0.12 * math.sin(t * 1.4 + phase);
      final ds = (d.dx - scan).abs();
      if (ds < 30) a += (1 - ds / 30) * 0.5;
      if (f != null && s.near > 0.01) {
        final dd = (d - f).distance;
        if (dd < 60) a += (1 - dd / 60) * 0.7 * s.near;
      }
      for (final (p, at) in s.taps) {
        final age = t - at, r = age * 160;
        final off = ((d - p).distance - r).abs();
        if (off < 12) a += (1 - off / 12) * 0.9 * math.max(0, 1 - age / 1.8);
      }
      final b = (a.clamp(0.0, 1.0) * (levels - 1)).round();
      buckets[b].add(d);
    }
    for (var b = 0; b < levels; b++) {
      if (buckets[b].isEmpty) continue;
      canvas.drawPoints(
        ui.PointMode.points,
        buckets[b],
        Paint()
          ..color = _gold.withValues(alpha: math.max(0.12, b / (levels - 1)))
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round,
      );
    }

    // Signals from HQ to the estates.
    final hq = _p(_hq);
    for (final (site, t0) in s.arcs) {
      final age = (t - t0) * 0.6;
      if (age > 1.6) continue;
      final to = _p(sites[site]);
      final ctrl = Offset(
        (hq.dx + to.dx) / 2,
        math.min(hq.dy, to.dy) - (to - hq).distance * 0.35,
      );
      Offset at(double u) =>
          hq * ((1 - u) * (1 - u)) + ctrl * (2 * (1 - u) * u) + to * (u * u);
      final p = math.min(1.0, age);
      final fade = age > 1 ? 1 - (age - 1) / 0.6 : 1.0;
      final path = Path()..moveTo(hq.dx, hq.dy);
      final n = (30 * p).round();
      for (var i = 1; i <= n; i++) {
        final q = at(i / 30);
        path.lineTo(q.dx, q.dy);
      }
      canvas
        ..drawPath(
          path,
          Paint()
            ..color = _gold.withValues(alpha: 0.35 * fade)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.1,
        )
        ..drawCircle(
          at(p),
          2.2,
          Paint()..color = const Color(0xFFFFECB4).withValues(alpha: fade),
        );
      if (age > 1) {
        canvas.drawCircle(
          to,
          (age - 1) * 30,
          Paint()
            ..color = _gold.withValues(alpha: 0.8 * fade)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.1,
        );
      }
    }

    // HQ beacon and its label.
    final pulse = (t * 0.8) % 1;
    canvas
      ..drawCircle(
        hq,
        4 + pulse * 16,
        Paint()
          ..color = const Color(0xFFFFDC96).withValues(alpha: 1 - pulse)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1,
      )
      ..drawCircle(hq, 3, Paint()..color = const Color(0xFFFFE6A8));
    // Label up in the empty sea north-east, with a thin line to HQ.
    final tag = _p((104.3, 7.0));
    canvas.drawLine(
      hq,
      tag + Offset(-3, _label.height / 2),
      Paint()
        ..color = _gold.withValues(alpha: 0.35)
        ..strokeWidth = 0.8,
    );
    _label.paint(canvas, tag);
  }

  static final _label = TextPainter(
    text: TextSpan(
      text: 'IBU PEJABAT RISDA',
      style: TextStyle(
        fontSize: 9,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.4,
        color: _gold.withValues(alpha: 0.55),
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  @override
  bool shouldRepaint(_MapPainter old) => false;
}
