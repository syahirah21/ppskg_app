import 'dart:async';

import 'package:flutter/material.dart';
import '../hos_smartmap.dart' show aset;
import 'package:flutter/services.dart';

import '../widgets/smartmap_look.dart';

/// What the tiles, dots and short line show for each app.
const _slides = [
  ('PPSKG', 'Lot getah Malaysia, di hujung jari.'),
  ('RPG · Akan datang', 'Rawatan penyakit getah.'),
  ('Agronomi · Akan datang', 'Kajian dan pengesahan.'),
];

/// "Mula": the first screen whenever the phone app is opened signed out,
/// before Log masuk. The highlight moves across the three apps by itself, or
/// by tapping a tile or dot, or swiping; the label and short line follow it.
class GetStartedScreen extends StatefulWidget {
  final VoidCallback onStart;

  const GetStartedScreen({super.key, required this.onStart});

  @override
  State<GetStartedScreen> createState() => _GetStartedScreenState();
}

class _GetStartedScreenState extends State<GetStartedScreen> {
  int _current = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _restartTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _restartTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(
      const Duration(milliseconds: 3400),
      (_) => setState(() => _current = (_current + 1) % _slides.length),
    );
  }

  void _show(int i) {
    HapticFeedback.selectionClick();
    setState(() => _current = i % _slides.length);
    _restartTimer();
  }

  void _swipe(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0;
    if (v.abs() < 120) return;
    _show(_current + (v < 0 ? 1 : _slides.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final (label, line) = _slides[_current];
    return Scaffold(
      backgroundColor: Sm.cream,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: SafeArea(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragEnd: _swipe,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                  child: Column(
                    children: [
                      const Spacer(),
                      _Collage(current: _current, onTap: _show),
                      const SizedBox(height: 44),
                      SmRise(
                        delay: const Duration(milliseconds: 450),
                        child: _Swap(
                          value: label,
                          child: _Chip(key: ValueKey(label), label: label),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SmRise(
                        delay: const Duration(milliseconds: 550),
                        child: Text.rich(
                          TextSpan(
                            children: [
                              const TextSpan(text: 'Satu akaun.\n'),
                              TextSpan(
                                text: 'Tiga aplikasi.',
                                style: Sm.serif(size: 27, color: Sm.goldDeep),
                              ),
                            ],
                          ),
                          textAlign: TextAlign.center,
                          style: Sm.serif(size: 27),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SmRise(
                        delay: const Duration(milliseconds: 650),
                        child: _Swap(
                          value: line,
                          child: Text(
                            line,
                            key: ValueKey(line),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12.5,
                              height: 1.5,
                              color: Sm.muted,
                            ),
                          ),
                        ),
                      ),
                      const Spacer(),
                      SmRise(
                        delay: const Duration(milliseconds: 700),
                        child: _Dots(current: _current, onTap: _show),
                      ),
                      const SizedBox(height: 10),
                      SmRise(
                        delay: const Duration(milliseconds: 750),
                        child: SmButton(
                          label: 'Mula sekarang',
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            widget.onStart();
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Cross-fades when the text changes.
class _Swap extends StatelessWidget {
  final String value;
  final Widget child;

  const _Swap({required this.value, required this.child});

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 280),
    child: child,
  );
}

class _Chip extends StatelessWidget {
  final String label;

  const _Chip({super.key, required this.label});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(99),
      border: Border.all(color: Sm.line),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: const BoxDecoration(
            color: Sm.gold,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 7),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Sm.ink,
          ),
        ),
      ],
    ),
  );
}

/// One dot per app; the current one is long.
class _Dots extends StatelessWidget {
  final int current;
  final ValueChanged<int> onTap;

  const _Dots({required this.current, required this.onTap});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      for (var i = 0; i < _slides.length; i++)
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onTap(i),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 350),
              curve: Sm.ease,
              width: i == current ? 22 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: i == current ? Sm.forest : const Color(0xFFCFCAB8),
                borderRadius: BorderRadius.circular(9),
              ),
            ),
          ),
        ),
    ],
  );
}

/// The four floating tiles: the RISDA logo, then PPSKG, RPG and Agronomi.
class _Collage extends StatelessWidget {
  final int current;
  final ValueChanged<int> onTap;

  const _Collage({required this.current, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(24);

    Widget place({
      required int order,
      required double left,
      required double top,
      required Widget child,
    }) => Positioned(
      left: left,
      top: top,
      child: SmRise(
        delay: Duration(milliseconds: 60 + order * 100),
        distance: 22,
        child: SmFloat(phase: order * 0.27, distance: 6, child: child),
      ),
    );

    Widget appTile({
      required int app,
      required Gradient? gradient,
      required Color? color,
      required SmIcon icon,
      required Color iconColor,
      required String name,
      required Color nameColor,
      required bool locked,
    }) {
      final on = current == app;
      return GestureDetector(
        onTap: () => onTap(app),
        child: AnimatedScale(
          scale: on ? 1.06 : 1,
          duration: const Duration(milliseconds: 450),
          curve: Sm.ease,
          child: AnimatedOpacity(
            opacity: on ? 1 : 0.62,
            duration: const Duration(milliseconds: 350),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 350),
              width: 122,
              height: 128,
              decoration: BoxDecoration(
                color: color,
                gradient: gradient,
                borderRadius: radius,
                boxShadow: [
                  if (on) const BoxShadow(color: Sm.gold, spreadRadius: 2.5),
                  BoxShadow(
                    color: Sm.forest.withValues(alpha: on ? 0.24 : 0.13),
                    blurRadius: on ? 32 : 26,
                    offset: Offset(0, on ? 18 : 14),
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SmAppIcon(icon, size: 54, color: iconColor),
                  if (locked)
                    Positioned(
                      right: 10,
                      top: 10,
                      child: Icon(
                        Icons.lock_outline_rounded,
                        size: 15,
                        color: iconColor,
                      ),
                    ),
                  Positioned(
                    left: 12,
                    bottom: 10,
                    child: Text(
                      name,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: nameColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      width: 256,
      height: 284,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          place(
            order: 0,
            left: 0,
            top: 0,
            child: Container(
              width: 122,
              height: 128,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF3A2C1E), Color(0xFF241B13)],
                ),
                borderRadius: radius,
                boxShadow: [
                  BoxShadow(
                    color: Sm.forest.withValues(alpha: 0.13),
                    blurRadius: 26,
                    offset: const Offset(0, 14),
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Image.asset(
                      aset('assets/images/risda_logo.png'),
                      width: 72,
                      height: 72,
                    ),
                  ),
                  const Positioned(
                    left: 12,
                    bottom: 10,
                    child: Text(
                      'SmartMap',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xD9F6F2E7),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          place(
            order: 1,
            left: 134,
            top: 16,
            child: appTile(
              app: 0,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Sm.goldSoft, Sm.gold],
              ),
              color: null,
              icon: SmIcon.ppskg,
              iconColor: Sm.forest,
              name: 'PPSKG',
              nameColor: Sm.ink,
              locked: false,
            ),
          ),
          place(
            order: 2,
            left: 0,
            top: 140,
            child: appTile(
              app: 1,
              gradient: null,
              color: Colors.white,
              icon: SmIcon.rpg,
              iconColor: Sm.green,
              name: 'RPG',
              nameColor: Sm.muted,
              locked: true,
            ),
          ),
          place(
            order: 3,
            left: 134,
            top: 156,
            child: appTile(
              app: 2,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF55683F), Sm.olive],
              ),
              color: null,
              icon: SmIcon.agronomi,
              iconColor: Sm.goldSoft,
              name: 'Agronomi',
              nameColor: const Color(0xD9F6F2E7),
              locked: true,
            ),
          ),
        ],
      ),
    );
  }
}
