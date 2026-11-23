import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/iso_estate.dart';
import '../widgets/smartmap_look.dart';

/// One page: the app it introduces, its key and words.
class _Page {
  final String eyebrow;
  final Color eyebrowColor;
  final String? status; // 'Dibuka' or 'Akan datang'; null on the last page
  final String title;
  final String? body;
  final List<(Color, String, _Mark)> legend;
  final Color background;

  const _Page({
    required this.eyebrow,
    required this.eyebrowColor,
    required this.status,
    required this.title,
    this.body,
    this.legend = const [],
    required this.background,
  });
}

enum _Mark { square, dot, ring, dashed }

const _pages = [
  _Page(
    eyebrow: 'PPSKG',
    eyebrowColor: Color(0xFF8FD3CC),
    status: 'Dibuka',
    title: 'Lot getah pekebun kecil, terkini di peta.',
    legend: [
      (Color(0xFFA9CB86), 'Bertoreh', _Mark.square),
      (Color(0xFFE7DDBF), 'Belum ditoreh', _Mark.square),
      (Sm.goldDeep, 'Lot dipilih', _Mark.ring),
    ],
    background: Color(0xFF2B1D10),
  ),
  _Page(
    eyebrow: 'RPG',
    eyebrowColor: Color(0xFFF2A06E),
    status: 'Akan datang',
    title: 'Jejak penyakit getah dan rawatannya.',
    legend: [
      (Sm.rpg, 'Kawasan dijangkiti', _Mark.dot),
      (Sm.ok, 'Telah dirawat', _Mark.dot),
    ],
    background: Color(0xFF311E10),
  ),
  _Page(
    eyebrow: 'AGRONOMI',
    eyebrowColor: Color(0xFFB3D88F),
    status: 'Akan datang',
    title: 'Data kajian lapangan, disahkan di lokasi.',
    legend: [
      (Sm.agronomi, 'Titik sampel', _Mark.dot),
      (Sm.agronomi, 'Plot kajian', _Mark.dashed),
    ],
    background: Color(0xFF2A2112),
  ),
  _Page(
    eyebrow: 'RISDA SMARTMAP',
    eyebrowColor: Color(0xFFF0CE7E),
    status: null,
    title: 'Satu akaun. Satu peta. Tiga aplikasi.',
    body:
        'Log masuk sekali untuk PPSKG, RPG dan Agronomi. Semua data di atas '
        'peta yang sama.',
    background: Color(0xFF34240F),
  ),
];

/// The figure card shown over the map for each app.
const _stats = [
  ('PAHANG', '1,284 lot', '68% sedang ditoreh'),
  ('RAUB · DIPANTAU', '37 kawasan', '12 telah dirawat'),
  ('KAJIAN 2026', '24 sampel', '18 telah disahkan'),
];

/// Pengenalan (redesigned 15-Nov-2026): shown the first time the phone app
/// is opened. One plot of land stays on screen while swiping; each page adds
/// one app's layer (PPSKG, RPG, Agronomi), and on the last page the layers
/// lift apart into a labelled stack. The PPSKG | RPG | Agronomi switcher
/// jumps between them.
class OnboardingScreen extends StatefulWidget {
  final VoidCallback onDone;

  const OnboardingScreen({super.key, required this.onDone});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  final _pager = PageController();
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  )..repeat();

  /// Seconds since Pengenalan opened: times the land's slow turn and the
  /// people walking round it.
  late final AnimationController _clock = AnimationController(
    vsync: this,
    upperBound: 100000,
    duration: const Duration(seconds: 100000),
  )..forward();

  /// Slideshow (16-Nov-2026): each page stays 3 seconds, shown by the bars
  /// at the top, then turns by itself. Swiping or the switcher still work;
  /// the last page waits for "Mula sekarang".
  late final AnimationController _auto =
      AnimationController(vsync: this, duration: const Duration(seconds: 3))
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed && mounted && !_dragging) {
            final i = _p.round();
            if (i < _pages.length - 1) _go(i + 1, haptic: false);
          }
        });
  int _page = 0;
  bool _dragging = false;

  @override
  void initState() {
    super.initState();
    _auto.forward();
  }

  void _onPage(int i) {
    setState(() => _page = i);
    _auto.stop();
    if (i == _pages.length - 1) {
      _auto.value = 1;
    } else {
      _auto.value = 0;
      if (!_dragging) _auto.forward();
    }
  }

  bool _onScroll(ScrollNotification n) {
    if (n is ScrollStartNotification && n.dragDetails != null) {
      _dragging = true;
      _auto.stop();
    } else if (n is ScrollEndNotification && _dragging) {
      _dragging = false;
      if (_page < _pages.length - 1) _auto.forward();
    }
    return false;
  }

  double get _p => _pager.hasClients && _pager.position.haveDimensions
      ? (_pager.page ?? 0)
      : 0;

  @override
  void dispose() {
    _pager.dispose();
    _pulse.dispose();
    _clock.dispose();
    _auto.dispose();
    super.dispose();
  }

  void _go(int i, {bool haptic = true}) {
    if (haptic) HapticFeedback.selectionClick();
    _pager.animateToPage(
      i,
      duration: const Duration(milliseconds: 640),
      curve: Sm.easeInOut,
    );
  }

  void _next() {
    final i = _p.round();
    if (i < _pages.length - 1) {
      _go(i + 1);
    } else {
      HapticFeedback.lightImpact();
      widget.onDone();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pager,
      builder: (context, _) {
        final p = _p;
        final a = p.floor().clamp(0, _pages.length - 1);
        final b = math.min(_pages.length - 1, a + 1);
        final bg = Color.lerp(
          _pages[a].background,
          _pages[b].background,
          (p - a).clamp(0.0, 1.0),
        )!;
        final cur = p.round().clamp(0, _pages.length - 1);
        final last = cur == _pages.length - 1;
        return Scaffold(
          backgroundColor: bg,
          body: AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.light,
            child: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(
                    children: [
                      // Logo and Langkau.
                      SmRise(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(22, 14, 12, 0),
                          child: Row(
                            children: [
                              const SmBrand(onDark: true),
                              const Spacer(),
                              TextButton(
                                onPressed: widget.onDone,
                                style: TextButton.styleFrom(
                                  foregroundColor: _D.soft,
                                  textStyle: const TextStyle(
                                    fontFamily: 'Nunito',
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                child: const Text('Langkau'),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        child: Stack(
                          children: [
                            // The pages (only the words move); swiping
                            // anywhere, map included, turns them.
                            NotificationListener<ScrollNotification>(
                              onNotification: _onScroll,
                              child: PageView.builder(
                                controller: _pager,
                                onPageChanged: _onPage,
                                itemCount: _pages.length,
                                itemBuilder: (context, i) => Column(
                                  children: [
                                    const Spacer(),
                                    const SizedBox(height: 56),
                                    SizedBox(
                                      height: 172,
                                      child: _Copy(page: _pages[i]),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            // Map and switcher on top; the map lets drags
                            // through to the pages underneath.
                            Column(
                              children: [
                                Expanded(
                                  child: IgnorePointer(
                                    child: SmRise(
                                      delay: const Duration(milliseconds: 90),
                                      child: _Stage(
                                        p: p,
                                        pulse: _pulse,
                                        clock: _clock,
                                      ),
                                    ),
                                  ),
                                ),
                                SmRise(
                                  delay: const Duration(milliseconds: 180),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 22,
                                    ),
                                    child: _Lens(p: p, onTap: _go),
                                  ),
                                ),
                                const IgnorePointer(
                                  child: SizedBox(height: 172),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      // Page count and the gold button.
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                        child: Row(
                          children: [
                            // Slideshow: the current page is a long bar
                            // filling for its 3 seconds, the others dots.
                            AnimatedBuilder(
                              animation: _auto,
                              builder: (context, _) => Row(
                                children: [
                                  for (var i = 0; i < _pages.length; i++)
                                    AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 300,
                                      ),
                                      curve: Sm.easeInOut,
                                      margin: const EdgeInsets.only(right: 6),
                                      width: i == _page ? 28 : 6,
                                      height: 6,
                                      clipBehavior: Clip.antiAlias,
                                      decoration: BoxDecoration(
                                        color: i < _page
                                            ? Sm.goldSoft.withValues(alpha: 0.7)
                                            : Colors.white.withValues(
                                                alpha: 0.22,
                                              ),
                                        borderRadius: BorderRadius.circular(3),
                                      ),
                                      alignment: Alignment.centerLeft,
                                      child: i == _page
                                          ? FractionallySizedBox(
                                              widthFactor: _auto.value,
                                              child: const ColoredBox(
                                                color: Sm.gold,
                                                child: SizedBox.expand(),
                                              ),
                                            )
                                          : null,
                                    ),
                                ],
                              ),
                            ),
                            const Spacer(),
                            SmGoldButton(
                              label: last ? 'Mula sekarang' : 'Seterusnya',
                              onPressed: _next,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The picture (22-Nov-2026): one isometric piece of RISDA land that stays
/// put while swiping; each page lights up its app's layer on it (PPSKG
/// lots, RPG spots, Agronomi plot), and the last page shows all three. The
/// land drifts gently up and down.
class _Stage extends StatelessWidget {
  final double p;
  final Animation<double> pulse;
  final Animation<double> clock;

  const _Stage({required this.p, required this.pulse, required this.clock});

  @override
  Widget build(BuildContext context) {
    // All layers together, page 3 -> 4, eased. Agronomi stays fully on
    // past its page so its land doesn't shrink and regrow on the way.
    final e = Curves.easeInOut.transform((p - 2).clamp(0.0, 1.0));
    double layer(int i) =>
        i == 2 && p >= 2 ? 1 : math.max((1 - (p - i).abs()).clamp(0.0, 1.0), e);
    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        // Soft gold glow under the land.
        Center(
          child: Transform.translate(
            offset: const Offset(0, 30),
            child: Container(
              width: 260,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Sm.gold.withValues(alpha: 0.2),
                    blurRadius: 70,
                    spreadRadius: 10,
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 40, 6, 4),
            child: AnimatedBuilder(
              animation: pulse,
              builder: (context, child) => Transform.translate(
                offset: Offset(0, -2 - 2 * math.sin(pulse.value * 2 * math.pi)),
                child: child,
              ),
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: IsoEstatePainter(
                    ppskg: layer(0),
                    rpg: layer(1),
                    agronomi: layer(2),
                    pulse: pulse,
                    clock: clock,
                    swing: 0.45,
                    walkers: true,
                  ),
                ),
              ),
            ),
          ),
        ),
        // Figure card for the current app.
        for (var i = 0; i < _stats.length; i++)
          Positioned(
            left: 22,
            top: 6 + (i - p) * 10,
            child: Opacity(
              opacity: (1 - (p - i).abs()).clamp(0.0, 1.0) * (1 - e),
              child: _StatCard(stat: _stats[i]),
            ),
          ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final (String, String, String) stat;

  const _StatCard({required this.stat});

  @override
  Widget build(BuildContext context) {
    final (k, v, sub) = stat;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 9, 14, 9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Sm.line),
        boxShadow: const [
          BoxShadow(
            color: Color(0x400E1C12),
            blurRadius: 26,
            offset: Offset(0, 12),
            spreadRadius: -18,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            k,
            style: const TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
              color: Sm.muted,
            ),
          ),
          Text(v, style: Sm.round(size: 18, color: Sm.ink)),
          const SizedBox(height: 2),
          Text(sub, style: const TextStyle(fontSize: 10, color: Sm.muted)),
        ],
      ),
    );
  }
}

/// PPSKG | RPG | Agronomi: the white highlight follows the page and, on the
/// last page, stretches across all three.
class _Lens extends StatelessWidget {
  final double p;
  final ValueChanged<int> onTap;

  const _Lens({required this.p, required this.onTap});

  static const _items = [
    ('PPSKG', Sm.teal, false),
    ('RPG', Sm.rpg, true),
    ('Agronomi', Sm.leaf, true),
  ];

  /// The chosen button's colour for each app.
  static const _fills = [Sm.teal, Sm.rpg, Sm.leaf];

  @override
  Widget build(BuildContext context) {
    final e = (p - 2).clamp(0.0, 1.0);
    final cur = p.round();
    // The chosen button takes its app's colour, blending while swiping;
    // on the last page it stretches across all three in gold.
    final a = p.floor().clamp(0, 2);
    final b = math.min(2, a + 1);
    final fill = Color.lerp(
      Color.lerp(_fills[a], _fills[b], (p - a).clamp(0.0, 1.0)),
      Sm.gold,
      e,
    )!;
    final onFill = Color.lerp(Colors.white, Sm.ink, e)!;
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final tw = box.maxWidth / 3;
          // The highlight fits its words (dot, name, lock) with some room
          // either side, gliding between them; on the last page it
          // stretches across all three.
          double fit(int i) {
            final (label, _, locked) = _items[i];
            final tp = TextPainter(
              text: TextSpan(
                text: label,
                style: const TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              textDirection: TextDirection.ltr,
            )..layout();
            return math.min(tw, 7 + 6 + tp.width + (locked ? 15 : 0) + 22);
          }

          final pc = p.clamp(0.0, 2.0);
          final ia = pc.floor(), ib = math.min(2, ia + 1);
          final f = pc - ia;
          final w0 = fit(ia) + (fit(ib) - fit(ia)) * f;
          final c0 = (ia + 0.5) * tw + tw * f;
          final left = (c0 - w0 / 2) * (1 - e);
          final width = w0 + (box.maxWidth - w0) * e;
          return Stack(
            children: [
              Positioned(
                left: left,
                top: 0,
                bottom: 0,
                width: width,
                child: Container(
                  decoration: BoxDecoration(
                    color: fill,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.18),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: fill.withValues(alpha: 0.45),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                        spreadRadius: -4,
                      ),
                    ],
                  ),
                ),
              ),
              Positioned.fill(
                child: Row(
                  children: [
                    for (final (i, (label, color, locked)) in _items.indexed)
                      Expanded(
                        child: Semantics(
                          button: true,
                          selected: e > 0.5 || i == cur,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => onTap(i),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    color: e > 0.5 || i == cur ? onFill : color,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  label,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: e > 0.5 || i == cur
                                        ? onFill
                                        : _D.soft,
                                  ),
                                ),
                                if (locked) ...[
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.lock_outline_rounded,
                                    size: 11,
                                    color:
                                        (e > 0.5 || i == cur ? onFill : _D.soft)
                                            .withValues(alpha: 0.75),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// The words for one page.
class _Copy extends StatelessWidget {
  final _Page page;

  const _Copy({required this.page});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                page.eyebrow,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                  color: page.eyebrowColor,
                ),
              ),
              if (page.status != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: page.status == 'Dibuka' ? Sm.okTint : Sm.sand,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    page.status!,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: page.status == 'Dibuka' ? Sm.ok : Sm.muted,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text(
            page.title,
            style: Sm.round(size: 24, color: _D.text).copyWith(height: 1.15),
          ),
          const SizedBox(height: 8),
          if (page.body != null)
            Text(
              page.body!,
              style: const TextStyle(
                fontSize: 13,
                height: 1.55,
                color: _D.soft,
              ),
            ),
          if (page.legend.isNotEmpty)
            Wrap(
              spacing: 14,
              runSpacing: 4,
              children: [
                for (final (color, label, mark) in page.legend)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _LegendMark(color: color, mark: mark),
                      const SizedBox(width: 6),
                      Text(
                        label,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: _D.soft,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _LegendMark extends StatelessWidget {
  final Color color;
  final _Mark mark;

  const _LegendMark({required this.color, required this.mark});

  @override
  Widget build(BuildContext context) => Container(
    width: 9,
    height: 9,
    decoration: BoxDecoration(
      color: switch (mark) {
        _Mark.square || _Mark.dot => color,
        _Mark.ring => Colors.white,
        _Mark.dashed => null,
      },
      shape: mark == _Mark.dot || mark == _Mark.ring
          ? BoxShape.circle
          : BoxShape.rectangle,
      borderRadius: mark == _Mark.square || mark == _Mark.dashed
          ? BorderRadius.circular(2)
          : null,
      border: switch (mark) {
        _Mark.ring => Border.all(color: color, width: 2),
        _Mark.dashed => Border.all(color: color, width: 1.4),
        _ => null,
      },
    ),
  );
}

/// Colours for words on the dark brown Pengenalan (16-Nov-2026).
class _D {
  _D._();

  static const text = Color(0xFFF6EEDC);
  static const soft = Color(0xFFC9B48F);
}
