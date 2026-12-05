import 'dart:math' as math;
import 'dart:ui';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:mkr_flutter/components/audio_wave.dart';
import 'package:mkr_flutter/components/lyrics_display.dart';
import 'package:mkr_flutter/utils/audio_handler.dart';
import 'package:mkr_flutter/utils/player_prefs.dart';

/// The player page. It shows the display picked in Settings; the floating
/// banner (in MainScreen) holds the song info and controls.
class ListenNowScreen extends StatelessWidget {
  const ListenNowScreen({super.key, required this.audioHandler});

  final AudioHandler audioHandler;

  /// Space kept free at the bottom so the banner does not hide the display.
  static const _bannerSpace = 170.0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ValueListenableBuilder(
        valueListenable: PlayerPrefs.display,
        builder: (context, display, _) => switch (display) {
          PlayerDisplay.logo => const _Logo(),
          PlayerDisplay.cover => _CoverDisplay(audioHandler: audioHandler),
          PlayerDisplay.wave => _WaveDisplay(audioHandler: audioHandler),
          PlayerDisplay.lyrics => LyricsDisplay(
            audioHandler: audioHandler,
            bottomSpace: _bannerSpace,
          ),
          PlayerDisplay.circle => _WaveDisplay(
            audioHandler: audioHandler,
            circular: true,
          ),
        },
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(bottom: ListenNowScreen._bannerSpace),
      child: Center(
        child: FractionallySizedBox(
          widthFactor: 0.6,
          child: Image(image: AssetImage('images/MKR-logo-long-blue.png')),
        ),
      ),
    );
  }
}

/// The cover at about 70% width over a blurred, dimmed copy of itself,
/// like Spotify and Apple Music. Falls back to the logo with no cover.
class _CoverDisplay extends StatelessWidget {
  const _CoverDisplay({required this.audioHandler});

  final AudioHandler audioHandler;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<MediaItem?>(
      stream: audioHandler.mediaItem,
      builder: (context, snapshot) {
        final art = snapshot.data?.artUri?.toString();
        if (art == null) return const _Logo();
        final image = NetworkImage(art);
        // Height of the status bar plus the clear title bar above us.
        final top = MediaQuery.paddingOf(context).top;
        return Stack(
          fit: StackFit.expand,
          children: [
            // Blurred, dimmed copy that runs up behind the title bar and
            // fades out at the very top, so the title stays readable.
            ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (rect) => LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: const [Colors.transparent, Colors.black],
                stops: [0, (top + 24) / rect.height],
              ).createShader(rect),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ImageFiltered(
                    imageFilter: ImageFilter.blur(sigmaX: 40, sigmaY: 40),
                    child: Image(
                      image: image,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox(),
                    ),
                  ),
                  const ColoredBox(color: Color(0x40000000)),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.only(
                top: top + 16,
                bottom: ListenNowScreen._bannerSpace,
              ),
              // A square: 70% of the width, at most 420px, and never taller
              // than the free space. A forced width would beat the 420px cap.
              child: LayoutBuilder(
                builder: (context, box) => Center(
                  child: SizedBox.square(
                    dimension: [
                      box.maxWidth * 0.7,
                      420.0,
                      box.maxHeight,
                    ].reduce(math.min),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x66000000),
                            blurRadius: 32,
                            offset: Offset(0, 12),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image(
                          image: image,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Image(
                            image: AssetImage('images/MKR-logo-small-blue.png'),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _WaveDisplay extends StatelessWidget {
  const _WaveDisplay({required this.audioHandler, this.circular = false});

  final AudioHandler audioHandler;
  final bool circular;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: ListenNowScreen._bannerSpace),
      child: Center(
        child: FractionallySizedBox(
          widthFactor: 0.9,
          child: SizedBox(
            // Tall, but never more than half the free height.
            // The ring needs a square, so it gets more height.
            height: circular
                ? (MediaQuery.sizeOf(context).height * 0.55).clamp(240, 480)
                : (MediaQuery.sizeOf(context).height * 0.4).clamp(160, 360),
            child: StreamBuilder<PlaybackState>(
              stream: audioHandler.playbackState,
              builder: (context, snapshot) => AudioWave(
                playing: snapshot.data?.playing ?? false,
                spectrum: audioSpectrum,
                circular: circular,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
