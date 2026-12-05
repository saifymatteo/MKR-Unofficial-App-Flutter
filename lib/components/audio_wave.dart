import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A smooth "mountain range" wave, mirrored top and bottom, with a light-cyan
/// to blue gradient. It moves while [playing] and settles low when paused.
/// Decorative: the shape does not come from the audio.
class AudioWave extends StatefulWidget {
  const AudioWave({super.key, required this.playing, this.peaks = 24});

  final bool playing;

  /// Number of control points across the width.
  final int peaks;

  @override
  State<AudioWave> createState() => _AudioWaveState();
}

class _AudioWaveState extends State<AudioWave> with TickerProviderStateMixin {
  late final _time = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  )..repeat();

  /// 1 while playing, eases to 0 on pause.
  late final _level = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
    value: widget.playing ? 1 : 0,
  );

  @override
  void didUpdateWidget(AudioWave old) {
    super.didUpdateWidget(old);
    if (old.playing != widget.playing) {
      widget.playing ? _level.forward() : _level.reverse();
    }
  }

  @override
  void dispose() {
    _time.dispose();
    _level.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.infinite,
      painter: _WavePainter(time: _time, level: _level, peaks: widget.peaks),
    );
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter({required this.time, required this.level, required this.peaks})
    : super(repaint: Listenable.merge([time, level]));

  final Animation<double> time;
  final Animation<double> level;
  final int peaks;

  static const _gradient = LinearGradient(
    colors: [Color(0xFFA6E3FB), Color(0xFF6BB8F5), Color(0xFF3B4FE0)],
  );

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value * 2 * math.pi;
    final mid = size.height / 2;

    // Heights 0..1 for each control point; the ends taper to the midline.
    final heights = List.generate(peaks + 1, (i) {
      final x = i / peaks;
      final taper = math.sin(math.pi * x); // 0 at both ends
      final wave =
          (math.sin(t * 2 + x * 11) +
              math.sin(t * 3 + x * 23) * 0.6 +
              math.sin(t * 5 + x * 37) * 0.35) /
          1.95;
      // A power above 1 keeps clear peaks without flattening the rest.
      final playingHeight = 0.18 + 0.82 * math.pow(wave.abs(), 1.3);
      final h = 0.12 + (playingHeight - 0.12) * level.value;
      return h * (0.4 + 0.6 * taper) * (i == 0 || i == peaks ? 0 : 1);
    });

    // Smooth curve through the points (Catmull-Rom as cubic Béziers),
    // drawn once above the midline and mirrored below.
    Offset point(int i, double sign) => Offset(
      size.width * i / peaks,
      mid - sign * heights[i.clamp(0, peaks)] * mid,
    );

    final path = Path()..moveTo(0, mid);
    for (final sign in [1.0, -1.0]) {
      final order = sign > 0
          ? List.generate(peaks + 1, (i) => i)
          : List.generate(peaks + 1, (i) => peaks - i);
      for (var k = 0; k < order.length - 1; k++) {
        final step = sign > 0 ? 1 : -1;
        final i = order[k];
        final p0 = point(i - step, sign);
        final p1 = point(i, sign);
        final p2 = point(i + step, sign);
        final p3 = point(i + 2 * step, sign);
        final c1 = p1 + (p2 - p0) / 6;
        final c2 = p2 - (p3 - p1) / 6;
        path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
      }
    }
    path.close();

    canvas.drawPath(
      path,
      Paint()..shader = _gradient.createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_WavePainter old) => old.peaks != peaks;
}
