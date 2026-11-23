import 'package:flutter/material.dart';

import 'map_layers.dart';
import 'smartmap_look.dart';

/// The tilted plot of land with one layer per app (PPSKG, RPG, Agronomi) for
/// Pilih Aplikasi. The chosen app's layer rises above the base map and
/// fades in; the others sink away. The plot sways slowly.
class LayerStage extends StatefulWidget {
  /// Width and height of the square plot before tilting.
  final double size;

  /// 0 PPSKG, 1 RPG, 2 Agronomi.
  final int selected;

  const LayerStage({super.key, required this.size, required this.selected});

  @override
  State<LayerStage> createState() => _LayerStageState();
}

class _LayerStageState extends State<LayerStage> with TickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  )..repeat();
  late final AnimationController _sway = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    _sway.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    return SizedBox(
      width: size * 1.5,
      height: size * 0.95,
      child: AnimatedBuilder(
        animation: _sway,
        builder: (context, _) {
          final turn = -38 + 10 * Curves.easeInOut.transform(_sway.value);
          Widget layer(int i, double lift, double opacity) => Opacity(
            opacity: opacity,
            child: Transform(
              alignment: Alignment.center,
              transform: mapLayerMatrix(tiltDeg: 58, turnDeg: turn, lift: lift),
              child: CustomPaint(
                size: Size.square(size),
                painter: MapLayerPainter(
                  layer: MapLayer.values[i],
                  look: MapLook.paper,
                  pulse: _pulse,
                ),
              ),
            ),
          );

          return Stack(
            alignment: Alignment.center,
            children: [
              layer(0, 0, 1),
              for (var i = 1; i < 4; i++)
                TweenAnimationBuilder<double>(
                  tween: Tween(end: widget.selected == i - 1 ? 1.0 : 0.0),
                  duration: const Duration(milliseconds: 700),
                  curve: Sm.easeInOut,
                  builder: (context, v, _) => v <= 0.001
                      ? const SizedBox.shrink()
                      : layer(i, 2 + v * 16, v),
                ),
            ],
          );
        },
      ),
    );
  }
}
