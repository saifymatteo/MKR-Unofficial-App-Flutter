import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:mkr_flutter/l10n/app_localizations.dart';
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
            color: scheme.surfaceContainerHigh,
            elevation: 6,
            borderRadius: BorderRadius.circular(20),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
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
                  _VolumeSlider(label: l10n.volume),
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
  static const _logo = Image(
    image: AssetImage('images/MKR-logo-small-blue.png'),
    width: _size,
    height: _size,
  );

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<MediaItem?>(
      stream: audioHandler.mediaItem,
      builder: (context, snapshot) {
        final art = snapshot.data?.artUri;
        return ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: art == null
              ? _logo
              : Image.network(
                  art.toString(),
                  width: _size,
                  height: _size,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => _logo,
                ),
        );
      },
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
              style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
            ),
            Text(
              artist,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodySmall,
            ),
            _SourceStatus(audioHandler: audioHandler),
          ],
        );
      },
    );
  }
}

/// "FastCast: Ready", small and grey.
class _SourceStatus extends StatelessWidget {
  const _SourceStatus({required this.audioHandler});

  final AudioHandler audioHandler;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return StreamBuilder<dynamic>(
      stream: audioHandler.customState,
      builder: (context, source) => StreamBuilder<PlaybackState>(
        stream: audioHandler.playbackState,
        builder: (context, snapshot) {
          final status = switch (snapshot.data?.processingState) {
            AudioProcessingState.loading => l10n.statusLoading,
            AudioProcessingState.ready => l10n.statusReady,
            AudioProcessingState.buffering => l10n.statusBuffering,
            AudioProcessingState.error => l10n.statusError,
            _ => l10n.statusIdle,
          };
          final name = source.data is RadioSource
              ? (source.data as RadioSource).label
              : l10n.statusAudio;
          return Text(
            '$name: $status',
            maxLines: 1,
            style: TextStyle(fontSize: 10, color: Colors.grey[500]),
          );
        },
      ),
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
  const _VolumeSlider({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: PlayerPrefs.volume,
      builder: (context, volume, _) => Row(
        children: [
          Icon(
            volume == 0
                ? Icons.volume_off_rounded
                : volume < 0.5
                ? Icons.volume_down_rounded
                : Icons.volume_up_rounded,
            size: 20,
            color: Colors.grey[600],
          ),
          Expanded(
            child: Slider(
              value: volume,
              label: label,
              semanticFormatterCallback: (v) => '$label ${(v * 100).round()}%',
              activeColor: kMKRColorMain,
              onChanged: PlayerPrefs.setVolume,
              onChangeEnd: (_) => PlayerPrefs.saveVolume(),
            ),
          ),
        ],
      ),
    );
  }
}
