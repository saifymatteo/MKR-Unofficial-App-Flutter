import 'package:flutter/material.dart';

/// A grey box with a light band sweeping across it: the loading placeholder.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.size, this.radius = 10});

  final double size;
  final double radius;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final base = scheme.surfaceContainerHighest;
    final light = scheme.surfaceBright;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        // Move the band from left (-1) to right (+2) of the box.
        final x = -1 + _controller.value * 3;
        return Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            gradient: LinearGradient(
              begin: Alignment(x - 1, -0.3),
              end: Alignment(x + 1, 0.3),
              colors: [base, light, base],
              stops: const [0.35, 0.5, 0.65],
            ),
          ),
        );
      },
    );
  }
}
