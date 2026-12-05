import 'package:audio_service/audio_service.dart';

/// One place the station can be played from: a stream plus a "now playing" API.
class RadioSource {
  const RadioSource({
    required this.name,
    required this.label,
    required this.streamUrl,
    required this.metadataUrl,
    required this.parse,
  });

  final String name;

  /// Shown on the switch button.
  final String label;
  final String streamUrl;
  final String metadataUrl;

  /// Turns the decoded JSON of [metadataUrl] into a [MediaItem], or null.
  final MediaItem? Function(Object? json) parse;
}

/// Title used when a source sends no song title. The UI shows its own
/// translated text instead.
const kUnknownTitle = 'Various Song';

/// [MediaItem.extras] key: when the song started on air, in Unix ms.
const kStartedAt = 'startedAt';

/// [MediaItem.extras] key: a second cover URL to use when the main one is
/// tiny. FastCast's "large" cover is sometimes a 67x100 thumbnail while its
/// "medium" one is 335x500.
const kArtAlt = 'artAlt';

/// Messages from the audio handler; the UI turns them into translated text.
sealed class SourceEvent {
  const SourceEvent();
}

/// [failed] sources did not load; the app now plays from [source].
class SourceFallback extends SourceEvent {
  const SourceFallback(this.failed, this.source);
  final List<String> failed;
  final String source;
}

/// No source loaded.
class AllSourcesFailed extends SourceEvent {
  const AllSourcesFailed();
}

/// Sources in the order the player tries them. Reorder to change the primary.
const radioSources = [mkrSource, fastcastSource];

/// Old host. Fallback while MKR moves to its own server.
const fastcastSource = RadioSource(
  name: 'fastcast',
  label: 'FastCast',
  streamUrl: 'https://usa10.fastcast4u.com/voicespl',
  metadataUrl: 'https://usa10.fastcast4u.com:3840/api/v2/history/?limit=1&offset=0&server=1',
  parse: parseFastcast,
);

/// MKR's own AzuraCast server, as used by mykampusradio.com (Dec 2026).
/// Hosted in their office, so it can be offline.
const mkrSource = RadioSource(
  // Saved as the user's pick on every install: keep this value, even though
  // the code and docs call it the MKR stream (docs/adr/0002).
  name: 'in-house',
  label: 'MKR',
  streamUrl: 'https://postiz.tailff2e54.ts.net:8443/listen/mkr/radio.mp3',
  metadataUrl: 'https://postiz.tailff2e54.ts.net:8443/api/nowplaying/mkr',
  parse: parseAzuraCast,
);

/// [sources] in the order to try them, starting at [first] and wrapping
/// around, so each source is tried once.
List<RadioSource> failoverOrder(List<RadioSource> sources, RadioSource first) {
  final start = sources.indexOf(first).clamp(0, sources.length);
  return [...sources.skip(start), ...sources.take(start)];
}

/// The source after [current], wrapping around.
RadioSource nextSource(List<RadioSource> sources, RadioSource current) =>
    failoverOrder(sources, current).skip(1).firstOrNull ?? current;

MediaItem? parseFastcast(Object? json) {
  if (json case {'results': [final Map<String, dynamic> track, ...]}) {
    return _mediaItem(
      id: track['id'],
      title: track['title'],
      artist: track['author'],
      album: track['album'],
      art: [track['img_large_url'], track['img_medium_url'], track['img_url']]
          .firstWhere(
            (url) => url is String && url.trim().isNotEmpty,
            orElse: () => null,
          ),
      artAlt: track['img_medium_url'],
      startedMs: track['ts'],
      lengthMs: track['length'],
    );
  }
  return null;
}

MediaItem? parseAzuraCast(Object? json) {
  if (json case {
    'now_playing': {'song': final Map<String, dynamic> song} && final now,
  }) {
    if (json['is_online'] == false) return null;
    final playedAt = now['played_at'], duration = now['duration'];
    return _mediaItem(
      startedMs: playedAt is num ? playedAt * 1000 : null,
      lengthMs: duration is num ? duration * 1000 : null,
      id: song['id'],
      title: song['title'],
      artist: song['artist'],
      album: song['album'],
      art: song['art'],
    );
  }
  return null;
}

MediaItem _mediaItem({
  required Object? id,
  required Object? title,
  required Object? artist,
  required Object? album,
  required Object? art,
  Object? artAlt,
  Object? startedMs,
  Object? lengthMs,
}) {
  String? text(Object? value) =>
      (value is String && value.trim().isNotEmpty) ? value.trim() : null;

  final titleText = text(title);
  final artistText = text(artist);
  return MediaItem(
    // MediaItem equality is by id only: include the text so a changed song
    // always counts as a new item.
    id: '${id ?? ''}|$titleText|$artistText',
    title: titleText ?? kUnknownTitle,
    artist: artistText,
    album: text(album),
    artUri: Uri.tryParse(text(art) ?? ''),
    isLive: true,
    duration: lengthMs is num ? Duration(milliseconds: lengthMs.round()) : null,
    extras: {
      if (startedMs is num) kStartedAt: startedMs.round(),
      if (text(artAlt) case final alt? when alt != text(art)) kArtAlt: alt,
    },
  );
}
