import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:mkr_flutter/l10n/app_localizations.dart';
import 'package:mkr_flutter/utils/constant.dart';
import 'package:mkr_flutter/utils/lyrics.dart';
import 'package:mkr_flutter/utils/radio_source.dart';

final _lyrics = LyricsService();

/// Full lyrics for the song on air, in a centred column the user can
/// scroll. With synced lyrics, the line the app thinks is being sung is
/// blue and the list follows it, unless the user has just scrolled.
/// Songs without synced lyrics show plain lyrics, or a "no lyrics" note.
class LyricsDisplay extends StatelessWidget {
  const LyricsDisplay({
    super.key,
    required this.audioHandler,
    required this.bottomSpace,
  });

  final AudioHandler audioHandler;
  final double bottomSpace;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top + kToolbarHeight;
    // No side padding here: the scroll area spans the page, so its scroll
    // bar sits at the page edge, not on the lyrics. _LyricsScroll centres
    // and pads the text itself.
    return Padding(
      padding: EdgeInsets.only(top: top, bottom: bottomSpace),
      child: _songLyrics(),
    );
  }

  Widget _songLyrics() {
    return StreamBuilder<MediaItem?>(
      stream: audioHandler.mediaItem,
      builder: (context, snapshot) {
        final item = snapshot.data;
        if (item == null ||
            item.title == kUnknownTitle ||
            item.artist == null) {
          return _Note(AppLocalizations.of(context).lyricsNone);
        }
        return FutureBuilder(
          // Keyed by song, so a new song starts a new lookup.
          key: ValueKey(item.id),
          future: _lyrics.fetch(
            title: item.title,
            artist: item.artist!,
            duration: item.duration,
          ),
          builder: (context, lyrics) {
            final l10n = AppLocalizations.of(context);
            // The song name under the note shows which song was checked,
            // so a new song with no lyrics still looks different.
            final song = '${item.title} · ${item.artist}';
            if (lyrics.connectionState != ConnectionState.done) {
              return _Note(l10n.lyricsLoading, song: song, busy: true);
            }
            final found = lyrics.data;
            if (found == null) return _Note(l10n.lyricsNone, song: song);
            final started = item.extras?[kStartedAt];
            if (found.synced.isNotEmpty && started is int) {
              return _SyncedLyrics(
                lines: found.synced,
                startedAt: DateTime.fromMillisecondsSinceEpoch(started),
              );
            }
            return _PlainLyrics(found.plain ?? '');
          },
        );
      },
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text, {this.song, this.busy = false});
  final String text;
  final String? song;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (busy) ...[
              SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: kMKRColorMain,
                ),
              ),
              const SizedBox(height: 16),
            ],
            Text(
              text,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(color: muted),
            ),
            if (song != null) ...[
              const SizedBox(height: 6),
              Text(
                song!,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: muted.withValues(alpha: 0.7),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PlainLyrics extends StatelessWidget {
  const _PlainLyrics(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return _LyricsScroll(
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.8),
      ),
    );
  }
}

class _SyncedLyrics extends StatefulWidget {
  const _SyncedLyrics({required this.lines, required this.startedAt});

  final List<LyricLine> lines;
  final DateTime startedAt;

  @override
  State<_SyncedLyrics> createState() => _SyncedLyricsState();
}

class _SyncedLyricsState extends State<_SyncedLyrics> {
  /// What we hear lags the server's clock by the stream's buffer. Only a
  /// guess, so the highlight is a hint and the user can scroll freely.
  static const _streamDelay = Duration(seconds: 3);

  /// After the user scrolls, wait this long before following again.
  static const _userHold = Duration(seconds: 5);

  late final List<GlobalKey> _keys = [
    for (final _ in widget.lines) GlobalKey(),
  ];
  late Timer _timer;
  int _index = -1;
  DateTime _userScrolledAt = DateTime(0);

  @override
  void initState() {
    super.initState();
    _tick();
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) => _tick());
    // Jump to the current line once the list has a size.
    WidgetsBinding.instance.addPostFrameCallback((_) => _follow(jump: true));
  }

  void _tick() {
    final position = DateTime.now().difference(widget.startedAt) - _streamDelay;
    final index = currentLine(widget.lines, position);
    if (index != _index) {
      setState(() => _index = index);
      _follow();
    }
  }

  /// Scrolls the current line to the middle, unless the user is reading.
  void _follow({bool jump = false}) {
    if (_index < 0 || DateTime.now().difference(_userScrolledAt) < _userHold) {
      return;
    }
    final line = _keys[_index].currentContext;
    if (line == null) return;
    Scrollable.ensureVisible(
      line,
      alignment: 0.5,
      duration: jump ? Duration.zero : const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final style = text.titleMedium!.copyWith(height: 1.4);
    return NotificationListener<UserScrollNotification>(
      // Only drags and wheel scrolls count, not our own auto scroll.
      onNotification: (_) {
        _userScrolledAt = DateTime.now();
        return false;
      },
      child: _LyricsScroll(
        child: Column(
          children: [
            for (var i = 0; i < widget.lines.length; i++)
              Padding(
                key: _keys[i],
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 300),
                  textAlign: TextAlign.center,
                  style: i == _index
                      ? style.copyWith(
                          fontWeight: FontWeight.w700,
                          color: kMKRColorMain,
                        )
                      : style.copyWith(
                          fontWeight: FontWeight.w500,
                          color: scheme.onSurface.withValues(alpha: 0.6),
                        ),
                  // An empty lyric line is a music break.
                  child: Text(
                    widget.lines[i].text.isEmpty ? '♪' : widget.lines[i].text,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The scrolling area for lyrics: full page width, with the text centred
/// in a readable column. The fade is a fixed band at each edge, and the
/// list has more padding than the band, so the first and last lines can
/// scroll fully clear of the fade.
class _LyricsScroll extends StatelessWidget {
  const _LyricsScroll({required this.child});
  final Widget child;

  /// Height of the fade at the top and the bottom.
  static const _fade = 40.0;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (rect) {
        final edge = (_fade / rect.height).clamp(0.0, 0.5);
        return LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [
            Colors.transparent,
            Colors.black,
            Colors.black,
            Colors.transparent,
          ],
          stops: [0, edge, 1 - edge, 1],
        ).createShader(rect);
      },
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: _fade + 16),
        child: Center(
          child: ConstrainedBox(
            // A readable line length, centred on wide screens.
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
