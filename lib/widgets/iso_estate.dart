import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../hos_smartmap.dart' show kNunito;

/// The picture on Pengenalan (22-Nov-2026): a small floating piece of RISDA
/// land drawn isometric, with rows of rubber trees in smallholder lots, two
/// roads, the RISDA office and kampung houses. Each module changes the land,
/// blending in as the pages are swiped:
/// - PPSKG colours the lots by status and marks one;
/// - RPG makes the trees in two lots look like they are dying (thin brown
///   crowns, bare branches, falling leaves), puts up red "+" treatment signs
///   there and a green tick at a treated lot, with officers inspecting;
/// - Agronomi widens the land on the left with mountains, a river running
///   from them across the front, its study plot with survey flags and
///   sample points, and officers looking around. The view eases out a
///   little to fit the wider land.
class IsoEstatePainter extends CustomPainter {
  /// How strongly each module shows, 0..1.
  final double ppskg;
  final double rpg;
  final double agronomi;

  /// Repeating 0..1; drives the breathing spots, leaves, water and people.
  final Animation<double> pulse;

  /// Log masuk: seconds since the page opened, and where the walking
  /// officer is at a given second (drawn among the trees at the right
  /// depth). Null on Pengenalan.
  final ValueListenable<double>? clock;
  final IsoWalker Function(double seconds)? walkerAt;

  /// A label over the chosen PPSKG lot's pin (Log masuk).
  final String? tag;

  /// Moves in closer around [focus] (a point in the drawing box).
  final double zoom;
  final Offset focus;

  /// Log masuk: a moving camera instead of [zoom] and [focus] — how close,
  /// where it looks, and how low it sits (below 1 flattens the ground, as
  /// if looking from nearer eye level) at a given second.
  final (double, Offset, double) Function(double seconds)? cameraAt;

  /// Pengenalan: how far the land turns each way (radians), slowly back
  /// and forth over about half a minute, and whether the people walk
  /// round it (both timed by [clock]).
  final double swing;
  final bool walkers;

  IsoEstatePainter({
    this.swing = 0,
    this.walkers = false,
    required this.ppskg,
    required this.rpg,
    required this.agronomi,
    required this.pulse,
    this.clock,
    this.walkerAt,
    this.tag,
    this.zoom = 1,
    this.focus = const Offset(175, 88),
    this.cameraAt,
  }) : super(repaint: clock == null ? pulse : Listenable.merge([pulse, clock]));

  // Isometric grid: N x N cells, each 24 wide and 12 tall on screen.
  static const _ox = 175.0, _oy = 22.0, _cw = 24.0, _ch = 12.0;
  static const _n = 14.0, _depth = 16.0;

  /// Width (in cells) of the extra land Agronomi adds on the left.
  static const _strip = 4.5;

  /// The slow turn of the land (Pengenalan): set for one paint, rotating
  /// every grid point round the middle of the land.
  static double _cos = 1, _sin = 0, _cx = 7, _cy = 7;
  static bool _turning = false;

  static (double, double) _turned(double gx, double gy) {
    if (!_turning) return (gx, gy);
    final dx = gx - _cx, dy = gy - _cy;
    return (_cx + dx * _cos - dy * _sin, _cy + dx * _sin + dy * _cos);
  }

  static Offset _p(double gx, double gy, [double z = 0]) {
    final (x, y) = _turned(gx, gy);
    return Offset(_ox + (x - y) * _cw / 2, _oy + (x + y) * _ch / 2 - z);
  }

  /// How far back a grid point is after the turn (bigger = nearer).
  static double _depthAt(double gx, double gy) {
    final (x, y) = _turned(gx, gy);
    return x + y;
  }

  static Path _poly(List<Offset> pts) => Path()..addPolygon(pts, true);

  static Path _rect(double a, double b, double c, double d, [double z = 0]) =>
      _poly([_p(a, b, z), _p(c, b, z), _p(c, d, z), _p(a, d, z)]);

  // The lots, as grid rectangles (a, b) to (c, d).
  static const _l1 = [0.5, 0.5, 4.4, 2.9];
  static const _l2 = [4.8, 0.5, 8.8, 2.9];
  static const _l3 = [0.5, 3.3, 4.4, 5.8];
  static const _l4 = [4.8, 3.3, 8.8, 5.8];
  static const _l5 = [0.5, 7.6, 4.4, 10.2];
  static const _l6 = [4.8, 7.6, 8.8, 10.2];
  static const _l7 = [0.5, 11.3, 8.8, 13.6]; // Agronomi study plot
  static const _lots = [_l1, _l2, _l3, _l4, _l5, _l6];

  /// Lots not yet tapped (younger, smaller trees; beige on PPSKG).
  static const _young = [_l2, _l5];

  /// Lots with diseased trees on RPG.
  static const _sick = [_l1, _l3];

  /// The river across the front, as grid y for a grid x.
  static double _riverY(double gx) => 10.75 + 0.12 * math.sin(gx * 1.3);

  /// The river coming down from the mountains, as grid x for a grid y.
  static double _riverX(double gy) => -3.0 + 0.2 * math.sin(gy * 1.5);

  static Path _lot(List<double> r) => _rect(r[0], r[1], r[2], r[3]);

  static const _tapped = Color(0xFFA9CB86);
  static const _untapped = Color(0xFFE7DDBF);
  static const _gold = Color(0xFFA9790F);
  static const _rust = Color(0xFFC2571A);
  static const _treated = Color(0xFF2F7A3D);
  static const _plot = Color(0xFF3E5E26);
  static const _paper = Color(0xFFFCF1D2);
  static const _water = Color(0xFF7FB4C9);

  static const _leaf = Color(0xFF9DC27A);
  static const _leafLight = Color(0xFFBCD99D);
  static const _sickLeaf = Color(0xFFB08A4A);
  static const _sickLight = Color(0xFFC9A66B);
  static const _trunk = Color(0xFF8A6E4B);
  static const _deadWood = Color(0xFF6E5A44);

  /// Everything that stands up, with the grid point it stands on (sorted
  /// back to front at each paint, as the land turns). Each is drawn with
  /// the RPG and Agronomi strengths and the pulse.
  static final List<_Item> _standing = _buildStanding();

  static List<_Item> _buildStanding() {
    final items = <_Item>[];
    var count = 0;

    /// Grows [draw] up from [foot] by [k] (0..1).
    void grown(Canvas c, Offset foot, double k, void Function() draw) {
      c
        ..save()
        ..translate(foot.dx, foot.dy)
        ..scale(k)
        ..translate(-foot.dx, -foot.dy);
      draw();
      c.restore();
    }

    void tree(
      double gx,
      double gy,
      double r,
      double h, {
      bool sick = false,
      bool agroOnly = false,
      bool notAgro = false,
    }) {
      final drops = sick && count % 3 == 0;
      final dead = sick && count % 4 == 1;
      final phase = (count * 0.37) % 1;
      count++;
      items.add((
        gx,
        gy,
        (c, rpg, agro, t) {
          if (agroOnly && agro <= 0) return;
          if (notAgro && agro >= 1) return;
          final base = _p(gx, gy);
          void draw() {
            final s = sick ? rpg : 0.0;
            final top = base.dy - h;
            // The crown thins as the tree dies; some lose nearly all.
            final cr = r * (1 - s * (dead ? 0.85 : 0.45));
            final wood = Color.lerp(_trunk, _deadWood, s)!;
            c
              ..drawOval(
                Rect.fromCenter(
                  center: base + const Offset(2, 1),
                  width: r * 2,
                  height: r * 0.9,
                ),
                Paint()..color = const Color(0x2E7A6346),
              )
              ..drawRect(
                Rect.fromLTWH(base.dx - 0.9, top, 1.8, h),
                Paint()..color = wood,
              );
            if (s > 0) {
              // Bare branches showing through.
              final branch = Paint()
                ..color = _deadWood.withValues(alpha: s)
                ..strokeWidth = 1.1
                ..strokeCap = StrokeCap.round;
              final o = Offset(base.dx, top);
              c
                ..drawLine(o, o + Offset(-r * 0.9, -r * 1.0), branch)
                ..drawLine(o, o + Offset(r * 0.8, -r * 1.2), branch)
                ..drawLine(o, o + Offset(-r * 0.1, -r * 1.5), branch);
            }
            if (cr > 0.6) {
              c
                ..drawCircle(
                  Offset(base.dx, top - r * 0.6),
                  cr,
                  Paint()..color = Color.lerp(_leaf, _sickLeaf, s)!,
                )
                ..drawCircle(
                  Offset(base.dx - cr * 0.3, top - r * 0.6 - cr * 0.3),
                  cr * 0.5,
                  Paint()..color = Color.lerp(_leafLight, _sickLight, s)!,
                );
            }
            if (drops && s > 0) {
              // A leaf drifting down to the ground, fading as it lands.
              final k = (t + phase) % 1;
              final y = top - r * 0.2 + k * (h + r * 0.2);
              final x = base.dx + r * 0.8 + math.sin(k * math.pi * 3) * 2.5;
              c.drawOval(
                Rect.fromCenter(center: Offset(x, y), width: 2.6, height: 1.6),
                Paint()..color = _sickLeaf.withValues(alpha: s * (1 - k * 0.7)),
              );
            }
          }

          if (agroOnly) {
            grown(c, base, agro, draw);
          } else if (notAgro && agro > 0) {
            grown(c, base, 1 - agro, draw);
          } else {
            draw();
          }
        },
      ));
    }

    // Rubber trees in rows in each lot.
    for (final lot in _lots) {
      final young = _young.contains(lot);
      final sick = _sick.contains(lot);
      for (var gx = lot[0] + 0.55; gx < lot[2] - 0.2; gx += 0.95) {
        for (var gy = lot[1] + 0.55; gy < lot[3] - 0.2; gy += 0.95) {
          tree(gx, gy, young ? 3.6 : 5, young ? 6 : 9, sick: sick);
        }
      }
    }
    // A rubber grove on the front strip, giving way to Agronomi's study
    // plot as that page comes in.
    for (var gx = _l7[0] + 0.55; gx < _l7[2] - 0.2; gx += 0.95) {
      for (var gy = _l7[1] + 0.45; gy < _l7[3] - 0.1; gy += 0.95) {
        tree(gx, gy, 5, 9, notAgro: true);
      }
    }
    // Loose trees on the right.
    for (final (gx, gy) in const [
      (10.9, 0.8),
      (13.4, 1.2),
      (13.2, 4.6),
      (10.8, 5.4),
      (11.2, 8.0),
      (13.5, 8.3),
      (10.9, 13.1),
      (13.4, 13.3),
      (12.2, 13.5),
    ]) {
      tree(gx, gy, 6, 10);
    }
    // Forest on Agronomi's extra land, by the mountains and the river.
    for (final (gx, gy) in const [
      (-0.7, 7.4),
      (-1.5, 8.6),
      (-4.0, 7.6),
      (-0.8, 12.6),
      (-1.9, 13.3),
      (-3.9, 12.4),
      (-4.1, 9.4),
      (-0.6, 2.2),
    ]) {
      tree(gx, gy, 6, 10, agroOnly: true);
    }

    // Mountains on Agronomi's extra land, rising out of it.
    void mountain(double cx, double cy, double r, double height) {
      items.add((
        cx + r * 0.6,
        cy + r * 0.6,
        (c, rpg, agro, t) {
          if (agro <= 0) return;
          final h = height * agro;
          final apex = _p(cx, cy, h);
          final front = _p(cx + r, cy + r);
          final left = _p(cx - r, cy + r);
          final right = _p(cx + r, cy - r);
          c
            ..drawPath(
              _poly([left, front, apex]),
              Paint()..color = const Color(0xFF93AB7C),
            )
            ..drawPath(
              _poly([front, right, apex]),
              Paint()..color = const Color(0xFF718C60),
            )
            ..drawPath(
              _poly([
                Offset.lerp(apex, left, 0.3)!,
                apex,
                Offset.lerp(apex, front, 0.3)!,
              ]),
              Paint()..color = const Color(0xFFB2C59C),
            );
        },
      ));
    }

    mountain(-2.4, 1.7, 1.6, 74);
    mountain(-2.6, 4.3, 1.5, 54);
    mountain(-0.9, 0.6, 0.6, 26);

    // A box: flat top (office) or a pitched roof (house).
    void box(
      double a,
      double b,
      double c,
      double d,
      double h,
      Color top,
      Color left,
      Color right, {
      double roof = 0,
    }) {
      items.add((
        c - 0.25,
        d - 0.25,
        (cv, rpg, agro, t) {
          cv
            ..drawPath(
              _poly([_p(a, d), _p(c, d), _p(c, d, h), _p(a, d, h)]),
              Paint()..color = left,
            )
            ..drawPath(
              _poly([_p(c, b), _p(c, d), _p(c, d, h), _p(c, b, h)]),
              Paint()..color = right,
            );
          if (roof > 0) {
            final m = (b + d) / 2;
            cv
              ..drawPath(
                _poly([
                  _p(a, b, h),
                  _p(c, b, h),
                  _p(c, m, h + roof),
                  _p(a, m, h + roof),
                ]),
                Paint()..color = top,
              )
              ..drawPath(
                _poly([
                  _p(a, m, h + roof),
                  _p(c, m, h + roof),
                  _p(c, d, h),
                  _p(a, d, h),
                ]),
                Paint()..color = const Color(0xFFB5603A),
              )
              ..drawPath(
                _poly([_p(c, b, h), _p(c, d, h), _p(c, m, h + roof)]),
                Paint()..color = right,
              );
          } else {
            cv.drawPath(_rect(a, b, c, d, h), Paint()..color = top);
          }
        },
      ));
    }

    // RISDA office, with rows of windows on its front.
    box(
      10.8,
      1.8,
      13.2,
      4.0,
      34,
      Colors.white,
      const Color(0xFFE9E2D2),
      const Color(0xFFD6CCB6),
    );
    items.add((
      13.0,
      3.8,
      (c, rpg, agro, t) {
        final glass = Paint()..color = const Color(0xFFA9C2CF);
        for (var z = 8.0; z < 32; z += 7) {
          for (var gx = 11.1; gx < 13.0; gx += 0.55) {
            c.drawPath(
              _poly([
                _p(gx, 4.0, z),
                _p(gx + 0.3, 4.0, z),
                _p(gx + 0.3, 4.0, z + 3.5),
                _p(gx, 4.0, z + 3.5),
              ]),
              glass,
            );
          }
        }
      },
    ));
    // Kampung houses (kept clear of the river).
    const roofTop = Color(0xFFD9784A);
    const wall = Color(0xFFF4EEE0);
    const wallSide = Color(0xFFDDD3BD);
    box(11.0, 8.9, 12.3, 10.0, 9, roofTop, wall, wallSide, roof: 7);
    box(12.8, 11.7, 13.8, 12.7, 8, roofTop, wall, wallSide, roof: 6);
    box(10.9, 11.5, 11.9, 12.5, 8, roofTop, wall, wallSide, roof: 6);

    // RPG signboards: red "+" (needs treatment) at the sick lots, a green
    // tick at the treated one. They rise out of the ground with RPG.
    void sign(double gx, double gy, bool treat) {
      items.add((
        gx,
        gy,
        (c, rpg, agro, t) {
          if (rpg <= 0) return;
          final foot = _p(gx, gy);
          final h = 14 * rpg;
          c.drawRect(
            Rect.fromLTWH(foot.dx - 0.8, foot.dy - h, 1.6, h),
            Paint()..color = const Color(0xFF6B5638).withValues(alpha: rpg),
          );
          final board = RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(foot.dx, foot.dy - h - 5),
              width: 12,
              height: 11,
            ),
            const Radius.circular(2),
          );
          final mark = Paint()
            ..color = Colors.white.withValues(alpha: rpg)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round;
          final m = board.center;
          c.drawRRect(
            board,
            Paint()..color = (treat ? _rust : _treated).withValues(alpha: rpg),
          );
          if (treat) {
            c
              ..drawLine(m + const Offset(0, -3), m + const Offset(0, 3), mark)
              ..drawLine(m + const Offset(-3, 0), m + const Offset(3, 0), mark);
          } else {
            c.drawPath(
              Path()
                ..moveTo(m.dx - 3, m.dy)
                ..lineTo(m.dx - 0.8, m.dy + 2.2)
                ..lineTo(m.dx + 3.2, m.dy - 2.4),
              mark,
            );
          }
        },
      ));
    }

    sign(4.3, 2.75, true);
    sign(4.3, 5.65, true);
    sign(8.7, 10.05, false);

    // Agronomi survey flags at the corners of the study plot.
    void flag(double gx, double gy) {
      items.add((
        gx,
        gy,
        (c, rpg, agro, t) {
          if (agro <= 0) return;
          final foot = _p(gx, gy);
          final top = Offset(foot.dx, foot.dy - 16 * agro);
          c
            ..drawLine(
              foot,
              top,
              Paint()
                ..color = const Color(0xFF5A4A33).withValues(alpha: agro)
                ..strokeWidth = 1.2,
            )
            ..drawPath(
              _poly([
                top,
                top + const Offset(8, 2.5),
                top + const Offset(0, 5),
              ]),
              Paint()..color = const Color(0xFFE6B64A).withValues(alpha: agro),
            );
        },
      ));
    }

    flag(0.6, 11.4);
    flag(8.7, 11.4);
    flag(0.6, 13.5);
    flag(8.7, 13.5);

    // Small officers looking around: they rise with their module and turn
    // their heads slowly. [tudung] draws a headscarf, otherwise a cap;
    // [board] gives them a clipboard.
    void person(
      double gx,
      double gy, {
      required bool forRpg,
      required Color shirt,
      bool tudung = false,
      bool board = false,
      double phase = 0,
    }) {
      items.add((
        gx + 0.025,
        gy + 0.025,
        (c, rpg, agro, t) {
          final k = forRpg ? rpg : agro;
          if (k <= 0) return;
          final foot = _p(gx, gy);
          grown(c, foot, k, () {
            _figure(
              c,
              foot,
              shirt: shirt,
              tudung: tudung,
              board: board,
              look: math.sin((t + phase) * 2 * math.pi) * 0.9,
            );
          });
        },
      ));
    }

    // RPG officers inspecting the sick lots and the treated one.
    person(4.6, 1.9, forRpg: true, shirt: const Color(0xFF3E6E8E), board: true);
    person(
      4.6,
      4.7,
      forRpg: true,
      shirt: const Color(0xFFE9E2D2),
      tudung: true,
      phase: 0.4,
    );
    person(9.0, 9.3, forRpg: true, shirt: const Color(0xFF3E6E8E), phase: 0.7);
    // Agronomi officers by the river and the study plot.
    person(
      -1.9,
      10.0,
      forRpg: false,
      shirt: const Color(0xFF5E7A3A),
      phase: 0.2,
    );
    person(
      9.0,
      12.4,
      forRpg: false,
      shirt: const Color(0xFF5E7A3A),
      board: true,
    );
    person(
      4.6,
      13.85,
      forRpg: false,
      shirt: const Color(0xFFE9E2D2),
      tudung: true,
      board: true,
      phase: 0.6,
    );

    return items;
  }

  /// A small officer standing on [foot]: a cap, or a headscarf with
  /// [tudung]; [shirt]; a clipboard with [board]; the head turned by [look].
  /// [step] (-1..1) swings the legs and bobs the body when walking.
  static void _figure(
    Canvas c,
    Offset foot, {
    required Color shirt,
    bool tudung = false,
    bool board = false,
    double look = 0,
    double step = 0,
  }) {
    final x = foot.dx, y = foot.dy - step.abs() * 0.5;
    const skin = Color(0xFFC99A6E);
    final leg = Paint()
      ..color = const Color(0xFF3E3A44)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    c
      ..drawOval(
        Rect.fromCenter(
          center: Offset(x, foot.dy + 0.5),
          width: 7,
          height: 2.6,
        ),
        Paint()..color = const Color(0x337A6346),
      )
      ..drawLine(
        Offset(x - 1.1 + step * 1.4, foot.dy),
        Offset(x - 0.9, y - 5),
        leg,
      )
      ..drawLine(
        Offset(x + 1.1 - step * 1.4, foot.dy),
        Offset(x + 0.9, y - 5),
        leg,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x - 2.6, y - 11.5, 5.2, 7),
          const Radius.circular(2),
        ),
        Paint()..color = shirt,
      );
    final head = Offset(x + look, y - 14);
    if (tudung) {
      c
        ..drawPath(
          _poly([
            head + const Offset(-3.2, 0.5),
            head + const Offset(3.2, 0.5),
            Offset(x + 3, y - 9.5),
            Offset(x - 3, y - 9.5),
          ]),
          Paint()..color = const Color(0xFF6D5A8C),
        )
        ..drawCircle(head, 2.9, Paint()..color = const Color(0xFF6D5A8C))
        ..drawCircle(
          head + Offset(look * 0.5, 0.4),
          1.7,
          Paint()..color = skin,
        );
    } else {
      c
        ..drawCircle(head, 2.5, Paint()..color = skin)
        ..drawArc(
          Rect.fromCircle(center: head, radius: 2.6),
          math.pi,
          math.pi,
          true,
          Paint()..color = const Color(0xFF24402B),
        )
        ..drawRect(
          Rect.fromLTWH(head.dx + look * 0.8 - 0.4, head.dy - 0.4, 3.4, 0.9),
          Paint()..color = const Color(0xFF24402B),
        );
    }
    if (board) {
      c.drawRect(
        Rect.fromLTWH(x + 2.2, y - 9.5, 2.6, 3.4),
        Paint()..color = Colors.white,
      );
    }
  }

  /// People walking round the land on Pengenalan.
  static const _routes = [
    // A tapper along the main road.
    _Route(
      [(0.6, 6.45), (8.8, 6.45), (8.8, 6.95), (0.6, 6.95)],
      speed: 0.3,
      shirt: Color(0xFF8A5A3C),
    ),
    // An officer up and down the side road, over the bridge.
    _Route(
      [(9.45, 0.6), (9.45, 13.4), (9.95, 13.4), (9.95, 0.6)],
      speed: 0.36,
      start: 0.3,
      shirt: Color(0xFF3E6E8E),
      board: true,
    ),
    // An officer walking between the rubber rows.
    _Route(
      [(0.6, 3.1), (8.6, 3.1)],
      speed: 0.25,
      start: 0.5,
      shirt: Color(0xFFE9E2D2),
      tudung: true,
    ),
    // Agronomi: an officer along the river bank.
    _Route(
      [(-2.2, 6.1), (-2.2, 9.6)],
      speed: 0.28,
      shirt: Color(0xFF5E7A3A),
      agroOnly: true,
    ),
  ];

  Paint _fill(Color c, double a) => Paint()..color = c.withValues(alpha: a);

  Paint _line(Color c, double w, double a) => Paint()
    ..color = c.withValues(alpha: a)
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  void _pin(Canvas c, double gx, double gy, double z, Color color, double a) {
    final t = _p(gx, gy, z);
    final x = t.dx, y = t.dy;
    final path = Path()
      ..moveTo(x, y + 16)
      ..cubicTo(x, y + 16, x - 9, y + 7, x - 9, y + 1)
      ..arcToPoint(Offset(x + 9, y + 1), radius: const Radius.circular(9))
      ..cubicTo(x + 9, y + 7, x, y + 16, x, y + 16)
      ..close();
    c
      ..drawPath(path, _fill(_paper, a))
      ..drawPath(path, _line(color, 2, a))
      ..drawCircle(Offset(x, y + 1), 3.6, _fill(color, a));
  }

  void _ring(Canvas c, double gx, double gy, Color color, double a) {
    final r = Rect.fromCenter(center: _p(gx, gy), width: 28, height: 14);
    c
      ..drawOval(r, _fill(color, 0.18 * a))
      ..drawOval(r, _line(color, 2, a));
  }

  void _dashedLine(Canvas c, Path path, Paint paint) {
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 9) {
        c.drawPath(m.extractPath(d, math.min(d + 5, m.length)), paint);
      }
    }
  }

  /// The river: down from the mountains on the extra land, then across the
  /// front under a road bridge. Clipped to the land.
  void _river(Canvas c, Path land, double a, double t) {
    final path = Path();
    var first = true;
    void add(Offset o) {
      if (first) {
        path.moveTo(o.dx, o.dy);
        first = false;
      } else {
        path.lineTo(o.dx, o.dy);
      }
    }

    for (var gy = 5.4; gy < 10.2; gy += 0.25) {
      add(_p(_riverX(gy), gy));
    }
    for (var gx = _riverX(10.2) + 0.3; gx <= _n + 0.001; gx += 0.25) {
      add(_p(gx, _riverY(gx)));
    }
    c
      ..save()
      ..clipPath(land)
      ..drawPath(path, _line(_water, 7.5, a))
      ..drawPath(path, _line(const Color(0xFFA6CEDC), 2.2, 0.7 * a));
    // Ripples moving downstream.
    final ripple = _line(Colors.white, 1.1, 0.75 * a);
    for (final m in path.computeMetrics()) {
      for (var i = 0; i < 12; i++) {
        final d = ((i / 12 + t * 0.2) % 1) * m.length;
        c.drawPath(m.extractPath(d, math.min(d + 4, m.length)), ripple);
      }
    }
    c.restore();
    // Bridge: the road over the water, with rails.
    final y0 = _riverY(9.7) - 0.45;
    final y1 = _riverY(9.7) + 0.45;
    c.drawPath(_rect(9.2, y0, 10.2, y1), _fill(const Color(0xFFE2D6B8), a));
    final rail = _line(const Color(0xFF8A6E4B), 1.2, a);
    c
      ..drawLine(_p(9.2, y0, 3), _p(9.2, y1, 3), rail)
      ..drawLine(_p(10.2, y0, 3), _p(10.2, y1, 3), rail);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = pulse.value;
    final a = agronomi;
    // The drawing box widens and grows taller to fit Agronomi's land.
    final vbLeft = -60 * a, vbTop = -44 - 18 * a;
    final vbW = 350 + 60 * a, vbH = 264 + 18 * a;
    final s = math.min(size.width / vbW, size.height / vbH);
    canvas
      ..save()
      ..translate((size.width - vbW * s) / 2, (size.height - vbH * s) / 2)
      ..scale(s)
      ..translate(-vbLeft, -vbTop);
    var z = zoom, f = focus, low = 1.0;
    final cam = cameraAt?.call(clock?.value ?? 0);
    if (cam != null) (z, f, low) = cam;
    if (z != 1 || low != 1) {
      // Closer in: the focus point moves to the middle of the box.
      final mid = Offset(vbLeft + vbW / 2, vbTop + vbH / 2);
      canvas
        ..translate(mid.dx, mid.dy)
        ..scale(z, z * low)
        ..translate(-f.dx, -f.dy);
    }

    // Island: sides, top, roads, lot edges. Agronomi widens it leftwards.
    final x0 = -_strip * a;
    // The slow turn, round the middle of the land.
    final turn = swing * math.sin((clock?.value ?? 0) * 2 * math.pi / 28);
    _turning = turn != 0;
    _cos = math.cos(turn);
    _sin = math.sin(turn);
    _cx = (x0 + _n) / 2;
    _cy = _n / 2;
    final land = _rect(x0, 0, _n, _n);
    canvas
      ..drawPath(
        _poly([
          _p(x0, _n),
          _p(_n, _n),
          _p(_n, _n, -_depth),
          _p(x0, _n, -_depth),
        ]),
        Paint()..color = const Color(0xFFB89E6E),
      )
      ..drawPath(
        _poly([_p(_n, 0), _p(_n, _n), _p(_n, _n, -_depth), _p(_n, 0, -_depth)]),
        Paint()..color = const Color(0xFF9C8257),
      )
      ..drawPath(land, Paint()..color = const Color(0xFFF3EAD3));
    if (a > 0) {
      // The extra land is a little greener.
      canvas.drawPath(
        _rect(x0, 0, 0, _n),
        _fill(const Color(0xFFDDE5C4), 0.8 * a),
      );
    }
    final road = Paint()..color = const Color(0xFFE2D6B8);
    canvas
      ..drawPath(_rect(0, 6.2, _n, 7.2), road)
      ..drawPath(_rect(9.2, 0, 10.2, _n), road);
    final dash = Paint()..color = Colors.white.withValues(alpha: 0.9);
    for (var x = 0.3; x < _n; x += 0.9) {
      if (x < 9.0 || x > 10.4) {
        canvas.drawPath(_rect(x, 6.66, x + 0.45, 6.74), dash);
      }
    }
    final edge = _line(const Color(0xFFD3C49F), 1, 1);
    for (final lot in _lots) {
      canvas.drawPath(_lot(lot), edge);
    }

    if (a > 0) _river(canvas, land, a, t);

    // PPSKG: lots by status, one chosen.
    if (ppskg > 0) {
      for (final lot in _lots) {
        canvas.drawPath(
          _lot(lot),
          _fill(_young.contains(lot) ? _untapped : _tapped, 0.85 * ppskg),
        );
      }
      canvas.drawPath(_lot(_l4), _line(_gold, 2.5, ppskg));
    }

    // Agronomi: the study plot with its grid.
    if (a > 0) {
      canvas.drawPath(_lot(_l7), _fill(_plot, 0.14 * a));
      final grid = _line(_plot, 1, 0.6 * a);
      for (var x = 0.5 + 2.075; x < 8.8; x += 2.075) {
        canvas.drawLine(_p(x, _l7[1]), _p(x, _l7[3]), grid);
      }
      final mid = (_l7[1] + _l7[3]) / 2;
      canvas.drawLine(_p(0.5, mid), _p(8.8, mid), grid);
      _dashedLine(canvas, _lot(_l7), _line(_plot, 1.8, a));
    }

    // RPG: affected spots breathe; treated spots stay.
    if (rpg > 0) {
      final breathe = 0.35 + 0.65 * (0.5 + 0.5 * math.cos(t * 2 * math.pi));
      _ring(canvas, 2.4, 1.5, _rust, rpg * breathe);
      _ring(canvas, 3.3, 4.6, _rust, rpg * breathe);
      _ring(canvas, 6.7, 8.6, _treated, rpg);
      _ring(canvas, 1.5, 9.2, _treated, rpg);
    }

    // Everything standing, plus anyone walking, drawn back to front for
    // how the land is turned now.
    final sec = clock?.value ?? 0;
    final order = <(double, VoidCallback)>[
      for (final (gx, gy, draw) in _standing)
        (_depthAt(gx, gy), () => draw(canvas, rpg, a, t)),
    ];
    final walker = walkerAt?.call(sec);
    if (walker != null) {
      order.add((
        _depthAt(walker.gx, walker.gy) + 0.05,
        () => walker.paint(canvas, _p(walker.gx, walker.gy)),
      ));
    }
    if (walkers) {
      for (final (i, r) in _routes.indexed) {
        final k = r.agroOnly ? a : 1.0;
        if (k <= 0) continue;
        final (gx, gy, dx, dy) = r.at(sec);
        final foot = _p(gx, gy);
        // Head turned the way they walk on screen.
        final ahead = _p(gx + dx * 0.2, gy + dy * 0.2).dx - foot.dx;
        order.add((
          _depthAt(gx, gy) + 0.05,
          () {
            canvas
              ..save()
              ..translate(foot.dx, foot.dy)
              ..scale(k)
              ..translate(-foot.dx, -foot.dy);
            _figure(
              canvas,
              foot,
              shirt: r.shirt,
              tudung: r.tudung,
              board: r.board,
              look: ahead.sign * 0.7,
              step: math.sin(sec * 2 * math.pi * 1.4 + i),
            );
            canvas.restore();
          },
        ));
      }
    }
    order.sort((x, y) => x.$1.compareTo(y.$1));
    for (final (_, draw) in order) {
      draw();
    }

    // Markers above the trees.
    if (ppskg > 0) _pin(canvas, 6.8, 4.55, 30, _gold, ppskg);
    // The tag stays out of the close-up and fades in as the camera
    // pulls back.
    final tagShow = cam == null ? 1.0 : ((3.0 - z) / 1.75).clamp(0.0, 1.0);
    if (tag != null && ppskg > 0 && tagShow > 0) {
      canvas.saveLayer(
        null,
        Paint()..color = Colors.black.withValues(alpha: tagShow),
      );
      _tag(canvas, _p(6.8, 4.55, 30), tag!);
      canvas.restore();
    }
    if (rpg > 0) {
      _pin(canvas, 2.4, 1.5, 26, _rust, rpg);
      _pin(canvas, 3.3, 4.6, 26, _rust, rpg);
    }
    if (a > 0) {
      for (final (gx, gy) in const [(1.6, 11.9), (4.7, 13.1), (7.6, 11.9)]) {
        _pin(canvas, gx, gy, 14, _plot, a);
      }
    }
    canvas.restore();
    _turning = false;
  }

  /// A dark pill with [text], sitting over the pin whose top is at [at].
  void _tag(Canvas c, Offset at, String text) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          fontFamily: kNunito,
          fontSize: 8.5,
          fontWeight: FontWeight.w800,
          color: Color(0xFFFCF1D2),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final box = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: at + Offset(0, -18 + tp.height / 2 - 4),
        width: tp.width + 14,
        height: tp.height + 7,
      ),
      const Radius.circular(8),
    );
    c
      ..drawRRect(box, Paint()..color = const Color(0xFF3A2814))
      ..drawRRect(box, _line(const Color(0xFFE6B64A), 0.8, 0.7));
    tp.paint(c, Offset(box.left + 7, box.top + 3.5));
  }

  @override
  bool shouldRepaint(IsoEstatePainter old) =>
      old.ppskg != ppskg ||
      old.rpg != rpg ||
      old.agronomi != agronomi ||
      old.tag != tag ||
      old.zoom != zoom;
}

/// One standing thing on the land: the grid point it stands on and how to
/// draw it (with the RPG and Agronomi strengths and the pulse).
typedef _Item = (double, double, void Function(Canvas, double, double, double));

/// A walking route on Pengenalan: grid points walked in a loop at [speed]
/// cells a second, starting [start] (0..1) of the way round.
class _Route {
  final List<(double, double)> path;
  final double speed;
  final double start;
  final Color shirt;
  final bool tudung;
  final bool board;
  final bool agroOnly;

  const _Route(
    this.path, {
    required this.speed,
    this.start = 0,
    required this.shirt,
    this.tudung = false,
    this.board = false,
    this.agroOnly = false,
  });

  /// Where the walker is at [sec], and the way they are heading.
  (double, double, double, double) at(double sec) {
    final n = path.length;
    var total = 0.0;
    for (var i = 0; i < n; i++) {
      final (ax, ay) = path[i];
      final (bx, by) = path[(i + 1) % n];
      total += math.sqrt((bx - ax) * (bx - ax) + (by - ay) * (by - ay));
    }
    var s = (sec * speed + start * total) % total;
    for (var i = 0; i < n; i++) {
      final (ax, ay) = path[i];
      final (bx, by) = path[(i + 1) % n];
      final len = math.sqrt((bx - ax) * (bx - ax) + (by - ay) * (by - ay));
      if (s <= len || i == n - 1) {
        final u = len == 0 ? 0.0 : (s / len).clamp(0.0, 1.0);
        return (
          ax + (bx - ax) * u,
          ay + (by - ay) * u,
          len == 0 ? 0.0 : (bx - ax) / len,
          len == 0 ? 0.0 : (by - ay) / len,
        );
      }
      s -= len;
    }
    return (path[0].$1, path[0].$2, 0, 0);
  }
}

/// What the walking officer on Log masuk is doing.
enum WalkerMode { wave, walk, check, write, idle }

/// The walking officer at one moment: where they stand on the grid, which
/// way they face (1 right, -1 left, 0 towards the viewer), what they are
/// doing and how far into it ([phase], seconds into the move).
class IsoWalker {
  final double gx, gy;
  final double facing;
  final WalkerMode mode;
  final double phase;

  /// 0..1 while rising into view at the start.
  final double appear;

  const IsoWalker({
    required this.gx,
    required this.gy,
    required this.facing,
    required this.mode,
    required this.phase,
    this.appear = 1,
  });

  /// Draws the officer standing at [foot], a little bigger than the
  /// figures on Pengenalan.
  void paint(Canvas c, Offset foot) {
    if (appear <= 0) return;
    const scale = 1.35;
    c
      ..save()
      ..translate(foot.dx, foot.dy)
      ..scale(scale * appear);
    // Facing left: draw mirrored.
    if (facing < 0) c.scale(-1, 1);
    _body(c);
    c.restore();
  }

  void _body(Canvas c) {
    const skin = Color(0xFFC99A6E);
    const shirt = Color(0xFF3E6E8E);
    const trousers = Color(0xFF3E3A44);
    const cap = Color(0xFF24402B);
    final limb = Paint()
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    // Steps: legs swing and the body bobs a little while walking.
    final stride = mode == WalkerMode.walk
        ? math.sin(phase * 2 * math.pi * 1.6)
        : 0.0;
    final bob = mode == WalkerMode.walk ? -stride.abs() * 0.5 : 0.0;

    c.drawOval(
      Rect.fromCenter(center: const Offset(0, 0.5), width: 7, height: 2.6),
      Paint()..color = const Color(0x337A6346),
    );
    limb.color = trousers;
    c
      ..drawLine(Offset(-1.1 + stride * 1.4, 0), Offset(-0.9, -5 + bob), limb)
      ..drawLine(Offset(1.1 - stride * 1.4, 0), Offset(0.9, -5 + bob), limb);

    // Leaning in to look at the tree.
    c.save();
    final lean = switch (mode) {
      WalkerMode.check => 0.22 * math.min(1, phase * 2),
      WalkerMode.write => 0.06,
      _ => 0.0,
    };
    c
      ..translate(0, -5 + bob)
      ..rotate(facing == 0 ? 0 : lean)
      ..translate(0, 5 - bob);

    final hip = -5 + bob;
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-2.6, hip - 6.5, 5.2, 7),
        const Radius.circular(2),
      ),
      Paint()..color = shirt,
    );
    final shoulderL = Offset(-2.2, hip - 5.8);
    final shoulderR = Offset(2.2, hip - 5.8);
    limb
      ..color = shirt
      ..strokeWidth = 1.3;

    // Arms by what they are doing. The clipboard is in the back hand.
    switch (mode) {
      case WalkerMode.wave:
        // Right hand up, waving side to side.
        final a = -1.15 + 0.4 * math.sin(phase * 2 * math.pi * 1.0);
        final hand = shoulderR + Offset(math.cos(a) * 5.5, math.sin(a) * 5.5);
        c
          ..drawLine(shoulderR, hand, limb)
          ..drawCircle(hand, 1, Paint()..color = skin)
          ..drawLine(shoulderL, shoulderL + const Offset(-0.6, 4.4), limb);
        _clipboard(c, shoulderL + const Offset(-2.2, 3.2));
      case WalkerMode.walk:
        final sw = stride * 1.6;
        c
          ..drawLine(shoulderR, shoulderR + Offset(sw, 4.4), limb)
          ..drawLine(shoulderL, shoulderL + Offset(-sw, 4.4), limb);
        _clipboard(c, shoulderL + Offset(-sw - 1.6, 3.4));
      case WalkerMode.check:
        // Reaching out towards the trunk.
        final hand = shoulderR + const Offset(5, 1.2);
        c
          ..drawLine(shoulderR, hand, limb)
          ..drawCircle(hand, 0.9, Paint()..color = skin)
          ..drawLine(shoulderL, shoulderL + const Offset(-0.4, 4.4), limb);
        _clipboard(c, shoulderL + const Offset(-2, 3.4));
      case WalkerMode.write:
        // Clipboard held up in front, pen hand moving a little.
        final board = shoulderR + const Offset(1.2, 1.4);
        final pen =
            board + Offset(0.6 + math.sin(phase * 2 * math.pi * 3) * 0.7, 1.2);
        c.drawLine(shoulderL, board + const Offset(0, 2), limb);
        _clipboard(c, board);
        c
          ..drawLine(shoulderR, pen, limb)
          ..drawCircle(pen, 0.7, Paint()..color = skin);
      case WalkerMode.idle:
        c
          ..drawLine(shoulderR, shoulderR + const Offset(0.4, 4.4), limb)
          ..drawLine(shoulderL, shoulderL + const Offset(-0.4, 4.4), limb);
        _clipboard(c, shoulderL + const Offset(-2, 3.4));
    }

    // Head with the RISDA cap; the brim points the way they face.
    final head = Offset(0, hip - 9);
    c
      ..drawCircle(head, 2.5, Paint()..color = skin)
      ..drawArc(
        Rect.fromCircle(center: head, radius: 2.6),
        math.pi,
        math.pi,
        true,
        Paint()..color = cap,
      );
    if (facing == 0) {
      c.drawRect(
        Rect.fromLTWH(head.dx - 2.4, head.dy - 0.5, 4.8, 0.9),
        Paint()..color = cap,
      );
    } else {
      c.drawRect(
        Rect.fromLTWH(head.dx, head.dy - 0.5, 3.6, 0.9),
        Paint()..color = cap,
      );
    }
    c.restore();
  }

  void _clipboard(Canvas c, Offset at) {
    c
      ..drawRect(
        Rect.fromLTWH(at.dx - 1.3, at.dy - 1.7, 2.6, 3.4),
        Paint()..color = const Color(0xFF8A6E4B),
      )
      ..drawRect(
        Rect.fromLTWH(at.dx - 1.0, at.dy - 1.2, 2.0, 2.6),
        Paint()..color = Colors.white,
      );
  }
}

/// Log masuk's picture: the PPSKG land, closer in, with the chosen lot
/// tagged and one officer who waves to the user when the page opens, then
/// walks into the rubber lot and checks the trees one by one, writing on
/// a clipboard, and walks back out, over and over at a calm pace.
class LoginEstate extends StatefulWidget {
  const LoginEstate({super.key});

  @override
  State<LoginEstate> createState() => _LoginEstateState();
}

class _LoginEstateState extends State<LoginEstate>
    with TickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  )..repeat();
  final _clock = ValueNotifier<double>(0);
  double _last = 0;

  /// The officer's own clock: it moves on with each frame but skips long
  /// gaps (the app still starting, the screen not yet drawn), so the wave
  /// is always seen from its start.
  late final _ticker = createTicker((e) {
    final now = e.inMicroseconds / 1e6;
    _clock.value += math.min(now - _last, 1 / 30);
    _last = now;
  });

  @override
  void initState() {
    super.initState();
    // Start once the page is really on screen (the first frame drawn and a
    // moment more), so the user sees the wave from the beginning.
    WidgetsBinding.instance.waitUntilFirstFrameRasterized.then((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      if (mounted) _ticker.start();
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    _pulse.dispose();
    _clock.dispose();
    super.dispose();
  }

  // Where the officer starts (in the lot), the spot at the front where
  // they wave, the row between the trees they walk along, and the spots
  // they stop at (each beside a tree column of lot 4).
  static const _start = (8.5, 3.9);
  static const _waveAt = (9.4, 5.6);
  static const _row = 5.4;
  static const _entry = 9.0;
  static const _stops = [8.5, 7.55, 6.6, 5.65];

  static const _speed = 0.65; // grid cells a second
  static const _check = 2.0, _write = 1.6, _rest = 1.2;

  /// The officer at [t] seconds after the page opened.
  // The opening, in seconds: walking out to the front, waving, then
  // watching while the camera pulls back up.
  static const _walkInEnd = 2.6, _waveEnd = 6.2, _pullEnd = 8.7;

  static IsoWalker _at(double t) {
    // Walk out of the lot towards the user, close up.
    if (t < _walkInEnd) {
      final k = Curves.easeOut.transform(t / _walkInEnd);
      return IsoWalker(
        gx: _lerp(_start.$1, _waveAt.$1, k),
        gy: _lerp(_start.$2, _waveAt.$2, k),
        facing: 0,
        mode: WalkerMode.walk,
        phase: t,
        appear: Curves.easeOut.transform((t / 0.6).clamp(0.0, 1.0)),
      );
    }
    // Wave slowly; then stand while the camera rises.
    if (t < _pullEnd) {
      return IsoWalker(
        gx: _waveAt.$1,
        gy: _waveAt.$2,
        facing: 0,
        mode: t < _waveEnd ? WalkerMode.wave : WalkerMode.idle,
        phase: t - _walkInEnd,
      );
    }
    t -= _pullEnd;
    // Walk to the row entry.
    final toEntry = _dist(_waveAt, (_entry, _row)) / _speed;
    if (t < toEntry) {
      final k = t / toEntry;
      return IsoWalker(
        gx: _lerp(_waveAt.$1, _entry, k),
        gy: _lerp(_waveAt.$2, _row, k),
        facing: -1,
        mode: WalkerMode.walk,
        phase: t,
      );
    }
    t -= toEntry;
    // Then the round: tree by tree into the lot, and back out.
    final legs = <(double, double, WalkerMode, double)>[];
    var x = _entry;
    for (final stop in _stops) {
      legs
        ..add((x, stop, WalkerMode.walk, (x - stop) / _speed))
        ..add((stop, stop, WalkerMode.check, _check))
        ..add((stop, stop, WalkerMode.write, _write));
      x = stop;
    }
    legs
      ..add((x, _entry, WalkerMode.walk, (_entry - x) / _speed))
      ..add((_entry, _entry, WalkerMode.idle, _rest));
    final round = legs.fold(0.0, (s, l) => s + l.$4);
    t %= round;
    for (final (from, to, mode, length) in legs) {
      if (t < length) {
        final k = t / length;
        return IsoWalker(
          gx: _lerp(from, to, k),
          gy: _row,
          // Walking: the way they go. Checking and writing: towards the
          // tree, which is to their right.
          facing: mode == WalkerMode.walk
              ? (to > from ? 1 : -1)
              : (mode == WalkerMode.idle ? 0 : 1),
          mode: mode,
          phase: t,
        );
      }
      t -= length;
    }
    return const IsoWalker(
      gx: _entry,
      gy: _row,
      facing: 0,
      mode: WalkerMode.idle,
      phase: 0,
    );
  }

  /// The camera: close and low on the officer at first, then rising and
  /// pulling back to the view from above once they have waved.
  static (double, Offset, double) _camera(double t) {
    final w = _at(math.min(t, _pullEnd));
    final near = IsoEstatePainter._p(w.gx, w.gy) - const Offset(0, 16);
    final k = Curves.easeInOut.transform(
      ((t - _waveEnd) / (_pullEnd - _waveEnd)).clamp(0.0, 1.0),
    );
    return (
      _lerp(3.0, 1.25, k),
      Offset.lerp(near, const Offset(185, 80), k)!,
      _lerp(0.8, 1, k),
    );
  }

  static double _lerp(double a, double b, double k) => a + (b - a) * k;

  static double _dist((double, double) a, (double, double) b) =>
      math.sqrt(math.pow(a.$1 - b.$1, 2) + math.pow(a.$2 - b.$2, 2));

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: IsoEstatePainter(
            ppskg: 1,
            rpg: 0,
            agronomi: 0,
            pulse: _pulse,
            clock: _clock,
            walkerAt: _at,
            tag: 'Lot 05 · Bertoreh',
            cameraAt: _camera,
          ),
        ),
      ),
    );
  }
}
