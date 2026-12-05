import 'package:flutter/foundation.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Page transitions per platform. Android and iOS keep their native
/// transitions; web and desktop use [FadeThroughPageTransitionsBuilder].
PageTransitionsTheme appPageTransitions() {
  const fadeThrough = FadeThroughPageTransitionsBuilder();
  // Web reports the device's platform (Android on a phone browser), so it
  // needs its own check.
  if (kIsWeb) {
    return PageTransitionsTheme(
      builders: {
        for (final platform in TargetPlatform.values) platform: fadeThrough,
      },
    );
  }
  return const PageTransitionsTheme(
    builders: {
      TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.macOS: fadeThrough,
      TargetPlatform.windows: fadeThrough,
      TargetPlatform.linux: fadeThrough,
      TargetPlatform.fuchsia: fadeThrough,
    },
  );
}

/// Material's "fade through": the old page fades out, then the new page
/// fades in while it scales up from 92%. It suits pages that have no
/// parent and child relation, such as the sidebar's pages.
class FadeThroughPageTransitionsBuilder extends PageTransitionsBuilder {
  const FadeThroughPageTransitionsBuilder();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 300);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // The incoming page waits for the first 35% while the old one fades.
    final enter = CurvedAnimation(
      parent: animation,
      curve: const Interval(0.35, 1, curve: Curves.easeOut),
    );
    final exit = CurvedAnimation(
      parent: secondaryAnimation,
      curve: const Interval(0, 0.35, curve: Curves.easeIn),
    );
    return FadeTransition(
      opacity: ReverseAnimation(exit),
      child: FadeTransition(
        opacity: enter,
        child: ScaleTransition(
          scale: Tween(begin: 0.92, end: 1.0).animate(enter),
          // The page under a fading route must not show through: give it
          // the theme's background.
          child: ColoredBox(
            color: Theme.of(context).colorScheme.surface,
            child: child,
          ),
        ),
      ),
    );
  }
}
