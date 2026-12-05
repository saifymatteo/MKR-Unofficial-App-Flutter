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
    if (circular) return _paintRing(canvas, size, band);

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
    Shader shader() => _gradient.createShader(Offset.zero & size);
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
        final d = (x - at).abs() / width;
        final shape = 0.6 * math.exp(-d * d / 2) + 0.4 * math.exp(-d);
        // The tallest nearby peak wins, so peaks stay apart.
        h = math.max(h, amp * shape);
      }
      // A soft hairline wobble along the line, as in a real recording.
      final ripple = 0.02 * (1 + math.sin(x * 70)) * 0.5;
      // Taper to a point at both ends.
      final taper = math.pow(math.sin(math.pi * x), 0.7).toDouble();
      return (_flat + (math.min(h, 1.0) + ripple) * on) * taper;
    }

    final top = [
      for (var s = 0; s <= steps; s++)
        Offset(size.width * s / steps, mid - height(s / steps) * mid),
    ];
    final path = Path()..moveTo(top.first.dx, mid);
    for (final p in top) {
      path.lineTo(p.dx, p.dy);
    }
    for (final p in top.reversed) {
      path.lineTo(p.dx, 2 * mid - p.dy);
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  /// Bars on each half of the ring.
  static const _ringBars = 60;

  /// The ring: thin radial bars, like a sunburst. The spectrum runs down
  /// the right half and mirrors up the left, so bass sits at the top and
  /// there is no seam. Faded bars between them echo the flat wave's back
  /// layer.
  void _paintRing(Canvas canvas, Size size, double Function(int) band) {
    final centre = size.center(Offset.zero);
    final ring = size.shortestSide * 0.26;
    final reach = size.shortestSide / 2 - ring;
    final on = level.value;
    final count = peaks + 1;

    // Loudness at t (0 = bass, 1 = treble), blended between bands so
    // neighbouring bars rise and fall together.
    double loudness(double t) {
      final x = t * (count - 1);
      final i = x.floor().clamp(0, count - 2);
      final f = x - i;
      final v = band(i) * (1 - f) + band(i + 1) * f;
      return math.pow(v, 1.4).toDouble();
    }

    final shader = SweepGradient(
      // Mirrored, so both halves of the ring match.
      colors: [..._gradient.colors, ..._gradient.colors.reversed.skip(1)],
      transform: const GradientRotation(-math.pi / 2),
    ).createShader(Rect.fromCircle(center: centre, radius: reach + ring));
    final gap = 2 * math.pi * ring / (2 * _ringBars);
    final front = Paint()
      ..shader = shader
      ..strokeCap = StrokeCap.round
      ..strokeWidth = gap * 0.45;
    final back = Paint()
      ..shader = shader
      ..colorFilter = const ColorFilter.mode(Color(0x59FFFFFF), BlendMode.dstIn)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = gap * 0.35;

    void bar(double step, Paint paint, double scale) {
      final t = (step <= _ringBars ? step : 2 * _ringBars - step) / _ringBars;
      final angle = -math.pi / 2 + math.pi * step / _ringBars;
      final dir = Offset(math.cos(angle), math.sin(angle));
      // A short tick when idle; the music lengthens it outward and a
      // little inward.
      final length = (0.04 + 0.96 * loudness(t) * scale) * on;
      final outer = ring + 2 + length * reach;
      final inner = ring - 2 - length * reach * 0.12;
      canvas.drawLine(centre + dir * inner, centre + dir * outer, paint);
    }

    // Idle: a thin circle, so the display is not empty. It fades out as
    // the bars grow, so it never cuts through them.
    if (on < 1) {
      canvas.drawCircle(
        centre,
        ring,
        Paint()
          ..shader = shader
          ..colorFilter = ColorFilter.mode(
            Colors.white.withValues(alpha: 1 - on),
            BlendMode.dstIn,
          )
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
    if (on == 0) return;
    for (var k = 0; k < 2 * _ringBars; k++) {
      bar(k + 0.5, back, 0.75);
    }
    for (var k = 0; k < 2 * _ringBars; k++) {
      bar(k.toDouble(), front, 1);
    }
  }

  @override
  bool shouldRepaint(_WavePainter old) =>
      old.peaks != peaks || old.circular != circular;
}
