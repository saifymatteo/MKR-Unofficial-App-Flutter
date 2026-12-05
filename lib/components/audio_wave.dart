import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Animated bars that move while [playing] and settle flat when paused.
/// Decorative: the shape does not come from the audio.
class AudioWave extends StatefulWidget {
  const AudioWave({
    super.key,
    required this.playing,
    required this.color,
    this.bars = 32,
  });

  final bool playing;
  final Color color;
  final int bars;

  @override
  State<AudioWave> createState() => _AudioWaveState();
}

class _AudioWaveState extends State<AudioWave> with TickerProviderStateMixin {
  late final _time = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat();

  /// 1 while playing, eases to 0 on pause.
  late final _level = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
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
      painter: _WavePainter(
        time: _time,
        level: _level,
        color: widget.color,
        bars: widget.bars,
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter({
    required this.time,
    required this.level,
    required this.color,
    required this.bars,
  }) : super(repaint: Listenable.merge([time, level]));

  final Animation<double> time;
  final Animation<double> level;
  final Color color;
  final int bars;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value * 2 * math.pi;
    final gap = size.width / bars;
    final barWidth = gap * 0.55;
    final paint = Paint()..color = color;
    final mid = size.height / 2;
    for (var i = 0; i < bars; i++) {
      // Three sines at unrelated speeds read as "music" rather than a loop.
      final x = i / bars;
      final wave =
          (math.sin(t * 3 + x * 9) +
              math.sin(t * 5 + x * 23) * 0.6 +
              math.sin(t * 7 + x * 41) * 0.3) /
          1.9;
      final amp = 0.08 + level.value * (0.5 + 0.5 * wave.abs()) * 0.92;
      final h = math.max(barWidth, size.height * amp);
      final rect = Rect.fromCenter(
        center: Offset(gap * (i + 0.5), mid),
        width: barWidth,
        height: h,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(barWidth / 2)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_WavePainter old) =>
      old.color != color || old.bars != bars;
}
