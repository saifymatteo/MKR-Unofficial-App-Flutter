import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// A smooth "mountain range" wave, mirrored top and bottom, with a light-cyan
/// to blue gradient. With a [spectrum], each peak follows the loudness of one
/// pitch band (bass on the left, treble on the right). It is a flat line
/// until audio plays, and eases back to flat on pause.
class AudioWave extends StatefulWidget {
  const AudioWave({
    super.key,
    required this.playing,
    this.spectrum,
    this.peaks = 24,
    this.circular = false,
  });

  /// Draws the wave around a ring instead of along a line.
  final bool circular;

  final bool playing;

  /// FFT magnitudes 0..1, low to high pitch.
  final Stream<Float32List>? spectrum;

  /// Number of control points across the width.
  final int peaks;

  @override
  State<AudioWave> createState() => _AudioWaveState();
}

class _AudioWaveState extends State<AudioWave> with TickerProviderStateMixin {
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
      if (widget.playing) {
        _level.forward();
      } else {
        // The next play starts flat, not from the last song's shape.
        _level.reverse().whenComplete(() {
          if (!widget.playing && mounted) _bands.value = null;
        });
      }
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _bands.dispose();
    _level.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.infinite,
      painter: _WavePainter(
        level: _level,
        bands: _bands,
        peaks: widget.peaks,
        circular: widget.circular,
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter({
    required this.level,
    required this.bands,
    required this.peaks,
    required this.circular,
  }) : super(repaint: Listenable.merge([level, bands]));

  final bool circular;

  final Animation<double> level;
  final ValueListenable<List<double>?> bands;
  final int peaks;

  /// Half-height of the idle line, as a share of the half-height.
  static const _flat = 0.02;

  static const _gradient = LinearGradient(
    colors: [Color(0xFFA6E3FB), Color(0xFF6BB8F5), Color(0xFF3B4FE0)],
  );

  @override
  void paint(Canvas canvas, Size size) {
    final live = bands.value;
    double band(int i) => live != null && i < live.length ? live[i] : 0;

    // Fewer, broader peaks read better than one per band: average the
    // bands into groups. Even groups make the solid front peaks; odd
    // groups sit between them as a faded layer behind.
    const groups = 15;
    final count = peaks + 1;
    double group(int g) {
      final from = g * count ~/ groups, to = (g + 1) * count ~/ groups;
      var sum = 0.0;
      for (var i = from; i < to; i++) {
        sum += band(i);
      }
      return to > from ? sum / (to - from) : 0;
    }

    final front = [for (var g = 0; g < groups; g += 2) group(g)];
    final back = [for (var g = 1; g < groups; g += 2) group(g)];
    Shader shader() => circular
        ? SweepGradient(
            // Mirrored, so both sides of the ring match.
            colors: [..._gradient.colors, ..._gradient.colors.reversed.skip(1)],
            transform: const GradientRotation(-math.pi / 2),
          ).createShader(Offset.zero & size)
        : _gradient.createShader(Offset.zero & size);
    final paint = Paint()..shader = shader();

    _drawLayer(
      canvas,
      size,
      back,
      offset: 1,
      width: 0.03,
      paint: paint..color = const Color(0x73000000),
    );
    _drawLayer(
      canvas,
      size,
      front,
      offset: 0,
      width: 0.026,
      paint: Paint()..shader = shader(),
    );
  }

  /// Draws one mirrored layer. Each value in [peaks01] is one peak at an
  /// even spacing ([offset] 1 shifts it half a step), on a thin line.
  void _drawLayer(
    Canvas canvas,
    Size size,
    List<double> peaks01, {
    required int offset,
    required double width,
    required Paint paint,
  }) {
    final mid = size.height / 2;
    final n = peaks01.length;
    final steps = (size.width / 2).ceil().clamp(60, 600);
    final on = level.value;

    double height(double x) {
      var h = 0.0;
      for (var k = 0; k < n; k++) {
        // Spikes span 4%..96% of the width; the back layer sits in between.
        final at = 0.06 + 0.88 * (k + 0.5 * offset + 0.25) / n;
        // A power makes loud groups stand out over quiet ones.
        final amp = 0.03 + 0.97 * math.pow(peaks01[k], 1.4);
        // Half bell, half spike: round shoulders with a pointed tip.
        // The ring spreads each half over a half-circle, so peaks there
        // need more width to look as round as on the line.
        final d = (x - at).abs() / (circular ? width * 1.8 : width);
        final shape = 0.6 * math.exp(-d * d / 2) + 0.4 * math.exp(-d);
        // The tallest nearby peak wins, so peaks stay apart.
        h = math.max(h, amp * shape);
      }
      // A soft hairline wobble along the line, as in a real recording.
      final ripple = 0.02 * (1 + math.sin(x * 70)) * 0.5;
      // Taper to a point at both ends.
      final taper = circular
          ? 1.0
          : math.pow(math.sin(math.pi * x), 0.7).toDouble();
      return (_flat + (math.min(h, 1.0) + ripple) * on) * taper;
    }

    final Path path;
    if (circular) {
      // Around a ring: the spectrum runs down the right side and mirrors
      // up the left, so bass sits at the top and the seam never shows.
      final centre = size.center(Offset.zero);
      final ring = size.shortestSide * 0.3;
      final reach = size.shortestSide / 2 - ring;
      final points = 2 * steps;
      Offset at(int s, double sign) {
        final angle = -math.pi / 2 + 2 * math.pi * s / points;
        final t = s <= steps ? s / steps : (points - s) / steps;
        // Inward peaks are shorter, so the centre stays open.
        final r = ring + sign * height(t) * reach * (sign > 0 ? 1 : 0.2);
        return centre + Offset(math.cos(angle), math.sin(angle)) * r;
      }

      path = Path()
        ..addPolygon([for (var s = 0; s < points; s++) at(s, 1)], true);
      // The inner edge, as a hole (even-odd fill).
      path
        ..addPolygon([for (var s = 0; s < points; s++) at(s, -1)], true)
        ..fillType = PathFillType.evenOdd;
    } else {
      final top = [
        for (var s = 0; s <= steps; s++)
          Offset(size.width * s / steps, mid - height(s / steps) * mid),
      ];
      path = Path()..moveTo(top.first.dx, mid);
      for (final p in top) {
        path.lineTo(p.dx, p.dy);
      }
      for (final p in top.reversed) {
        path.lineTo(p.dx, 2 * mid - p.dy);
      }
      path.close();
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_WavePainter old) =>
      old.peaks != peaks || old.circular != circular;
}
