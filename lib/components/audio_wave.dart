import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// A smooth "mountain range" wave, mirrored top and bottom, with a light-cyan
/// to blue gradient. With a [spectrum], each peak follows the loudness of one
/// pitch band (bass on the left, treble on the right). Without one, or before
/// data arrives, it moves on its own. It settles low when paused.
class AudioWave extends StatefulWidget {
  const AudioWave({
    super.key,
    required this.playing,
    this.spectrum,
    this.peaks = 24,
  });

  final bool playing;

  /// FFT magnitudes 0..1, low to high pitch.
  final Stream<Float32List>? spectrum;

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

  /// Latest loudness per peak (0..1), or null before any audio data.
  final _bands = ValueNotifier<List<double>?>(null);
  StreamSubscription<Float32List>? _subscription;

  @override
  void initState() {
    super.initState();
    _listen();
  }

  void _listen() {
    _subscription?.cancel();
    _subscription = widget.spectrum?.listen((fft) {
      final next = _normalise(_toBands(fft, widget.peaks + 1));
      final old = _bands.value;
      // Ease toward the new shape so the wave does not jitter.
      _bands.value = old == null || old.length != next.length
          ? next
          : [
              for (var i = 0; i < next.length; i++)
                old[i] * 0.5 + next[i] * 0.5,
            ];
    });
  }

  /// Recent quietest and loudest level of each band.
  List<double>? _low, _high;

  /// Scales each band against its own recent range, so every band moves
  /// from low to high. Without this, bass always dominates and the wave
  /// looks like a wedge.
  List<double> _normalise(List<double> bands) {
    final low = _low ??= List.of(bands);
    final high = _high ??= [for (final b in bands) b + 0.05];
    return [
      for (var i = 0; i < bands.length; i++)
        () {
          // Each edge jumps out to a new extreme, then drifts slowly back.
          low[i] = math.min(bands[i], low[i] + (bands[i] - low[i]) * 0.02);
          high[i] = math.max(bands[i], high[i] + (bands[i] - high[i]) * 0.02);
          final range = math.max(high[i] - low[i], 0.05);
          final level = ((bands[i] - low[i]) / range).clamp(0.0, 1.0);
          // A power keeps peaks apart instead of a flat plateau.
          return math.pow(level, 1.5).toDouble();
        }(),
    ];
  }

  /// Groups FFT bins into [count] bands, bass on the left. Bands widen
  /// gently toward the treble, as hearing does.
  static List<double> _toBands(Float32List fft, int count) {
    // The top quarter of the bins is empty for radio streams.
    final usable = (fft.length * 0.75).floor();
    int edge(int i) => (usable * math.pow(i / count, 1.6)).round();
    return List.generate(count, (i) {
      final from = edge(i).clamp(0, usable - 1);
      final to = edge(i + 1).clamp(from + 1, usable);
      var sum = 0.0;
      for (var b = from; b < to; b++) {
        sum += fft[b];
      }
      return (sum / (to - from)).clamp(0.0, 1.0);
    });
  }

  @override
  void didUpdateWidget(AudioWave old) {
    super.didUpdateWidget(old);
    if (old.spectrum != widget.spectrum) _listen();
    if (old.playing != widget.playing) {
      widget.playing ? _level.forward() : _level.reverse();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _bands.dispose();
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
        bands: _bands,
        peaks: widget.peaks,
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter({
    required this.time,
    required this.level,
    required this.bands,
    required this.peaks,
  }) : super(repaint: Listenable.merge([time, level, bands]));

  final Animation<double> time;
  final Animation<double> level;
  final ValueListenable<List<double>?> bands;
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
      // Real audio when we have it; otherwise built-in motion.
      // A power above 1 keeps clear peaks without flattening the rest.
      final live = bands.value;
      final loudness = live != null && i < live.length
          ? live[i]
          : math.pow(wave.abs(), 1.3).toDouble();
      final playingHeight = 0.18 + 0.82 * loudness;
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
