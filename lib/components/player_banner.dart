import 'package:audio_service/audio_service.dart';

import 'package:flutter/material.dart';
import 'package:mkr_flutter/l10n/app_localizations.dart';
import 'package:mkr_flutter/components/shimmer.dart';
import 'package:mkr_flutter/utils/constant.dart';
import 'package:mkr_flutter/utils/player_prefs.dart';
import 'package:mkr_flutter/utils/radio_source.dart';

/// Floating card at the bottom: cover, song, source status, play/pause and
/// volume. Shown on every page.
class PlayerBanner extends StatelessWidget {
  const PlayerBanner({super.key, required this.audioHandler});

  final AudioHandler audioHandler;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Material(
            // Highest surface plus a thin outline, so the card stands out
            // from the page in dark mode too.
            color: scheme.surfaceContainerHighest,
            elevation: 6,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: scheme.outlineVariant),
            ),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      _Cover(audioHandler: audioHandler),
                      const SizedBox(width: 12),
                      Expanded(child: _SongText(audioHandler: audioHandler)),
                      const SizedBox(width: 8),
                      _PlayButton(audioHandler: audioHandler),
                    ],
                  ),
                  const SizedBox(height: 4),
                  _VolumeSlider(
                    label: l10n.volume,
                    muteLabel: l10n.mute,
                    unmuteLabel: l10n.unmute,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.audioHandler});

  final AudioHandler audioHandler;

  static const _size = 52.0;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<MediaItem?>(
      stream: audioHandler.mediaItem,
      builder: (context, snapshot) {
        // No song info yet: still loading.
        if (!snapshot.hasData) return const Shimmer(size: _size);
        final art = snapshot.data?.artUri;
        if (art == null) return const _NoCover(size: _size);
        return ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.network(
            art.toString(),
            width: _size,
            height: _size,
            fit: BoxFit.cover,
            // Fade the cover in over the shimmer when it arrives.
            frameBuilder: (_, child, frame, wasSync) => wasSync
                ? child
                : AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: frame == null ? const Shimmer(size: _size) : child,
                  ),
            errorBuilder: (_, _, _) => const _NoCover(size: _size),
          ),
        );
      },
    );
  }
}

/// Shown when a song has no cover or the cover fails to load:
/// a music note on a soft MKR-blue tile.
class _NoCover extends StatelessWidget {
  const _NoCover({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [kMKRColorMainLight, kMKRColorMain],
        ),
      ),
      child: Icon(
        Icons.music_note_rounded,
        color: Colors.white.withValues(alpha: 0.9),
        size: size * 0.5,
      ),
    );
  }
}

class _SongText extends StatelessWidget {
  const _SongText({required this.audioHandler});

  final AudioHandler audioHandler;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return StreamBuilder<MediaItem?>(
      stream: audioHandler.mediaItem,
      builder: (context, snapshot) {
        final rawTitle = snapshot.data?.title;
        final title = (rawTitle == null || rawTitle == kUnknownTitle)
            ? l10n.variousSong
            : rawTitle;
        final artist = snapshot.data?.artist ?? l10n.variousArtist;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: scheme.onSurface,
              ),
            ),
            Text(
              artist,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        );
      },
    );
  }
}

class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.audioHandler});

  final AudioHandler audioHandler;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return StreamBuilder<PlaybackState>(
      stream: audioHandler.playbackState,
      builder: (context, snapshot) {
        final playing = snapshot.data?.playing ?? false;
        final loading =
            snapshot.data?.processingState == AudioProcessingState.loading;
        return SizedBox.square(
          dimension: 48,
          child: loading
              ? Padding(
                  padding: const EdgeInsets.all(12),
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: kMKRColorMain,
                  ),
                )
              : IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: kMKRColorMain,
                    foregroundColor: Colors.white,
                  ),
                  tooltip: playing ? l10n.pause : l10n.play,
                  onPressed: playing ? audioHandler.pause : audioHandler.play,
                  icon: Icon(
                    playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  ),
                ),
        );
      },
    );
  }
}

class _VolumeSlider extends StatelessWidget {
  const _VolumeSlider({
    required this.label,
    required this.muteLabel,
    required this.unmuteLabel,
  });

  final String label;
  final String muteLabel;
  final String unmuteLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ValueListenableBuilder(
      valueListenable: PlayerPrefs.volume,
      builder: (context, volume, _) {
        final percent = (volume * 100).round();
        return Row(
          children: [
            // Same width as the cover above it, and filled like Play.
            SizedBox(
              width: _Cover._size,
              height: 36,
              child: IconButton.filledTonal(
                style: IconButton.styleFrom(
                  padding: EdgeInsets.zero,
                  shape: const StadiumBorder(),
                  backgroundColor: kMKRColorMain.withValues(alpha: 0.15),
                  foregroundColor: kMKRColorMain,
                ),
                tooltip: volume == 0 ? unmuteLabel : muteLabel,
                onPressed: PlayerPrefs.toggleMute,
                icon: Icon(
                  volume == 0
                      ? Icons.volume_off_rounded
                      : volume < 0.5
                      ? Icons.volume_down_rounded
                      : Icons.volume_up_rounded,
                  size: 20,
                ),
              ),
            ),
            Expanded(
              child: Slider(
                value: volume,
                label: label,
                semanticFormatterCallback: (v) =>
                    '$label ${(v * 100).round()}%',
                activeColor: kMKRColorMain,
                onChanged: PlayerPrefs.setVolume,
                onChangeEnd: (_) => PlayerPrefs.saveVolume(),
              ),
            ),
            // Same width as Play above it, so the slider ends under the
            // song text.
            SizedBox(
              width: 48,
              child: Text(
                '$percent',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
