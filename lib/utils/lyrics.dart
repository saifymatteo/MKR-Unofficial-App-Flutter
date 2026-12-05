import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// One lyric line and when it starts in the song.
class LyricLine {
  const LyricLine(this.at, this.text);
  final Duration at;
  final String text;
}

/// Lyrics for one song: [synced] lines with times, or only [plain] text.
class Lyrics {
  const Lyrics({this.synced = const [], this.plain});
  final List<LyricLine> synced;
  final String? plain;
}

/// Parses LRC text ("[01:23.45] words") into lines sorted by time.
/// A line with several time tags appears once per tag.
List<LyricLine> parseLrc(String lrc) {
  final tag = RegExp(r'\[(\d+):(\d+(?:\.\d+)?)\]');
  final lines = <LyricLine>[];
  for (final row in const LineSplitter().convert(lrc)) {
    final tags = tag.allMatches(row).toList();
    if (tags.isEmpty) continue;
    final text = row.substring(tags.last.end).trim();
    for (final t in tags) {
      final ms =
          int.parse(t[1]!) * 60000 + (double.parse(t[2]!) * 1000).round();
      lines.add(LyricLine(Duration(milliseconds: ms), text));
    }
  }
  return lines..sort((a, b) => a.at.compareTo(b.at));
}

/// Index of the line sung at [position], or -1 before the first line.
int currentLine(List<LyricLine> lines, Duration position) {
  var index = -1;
  for (var i = 0; i < lines.length && lines[i].at <= position; i++) {
    index = i;
  }
  return index;
}

/// Looks lyrics up on LRCLIB (lrclib.net), a free, open lyrics database.
/// Many local indie songs are not there; those give null.
class LyricsService {
  final _cache = <String, Lyrics?>{};

  Future<Lyrics?> fetch({
    required String title,
    required String artist,
    Duration? duration,
  }) async {
    final key = '$artist|$title';
    if (_cache.containsKey(key)) return _cache[key];
    final found =
        await _get(title, artist, duration) ?? await _search(title, artist);
    return _cache[key] = found;
  }

  /// Exact match on title, artist and (if known) length.
  Future<Lyrics?> _get(String title, String artist, Duration? duration) async {
    final json = await _call('get', {
      'track_name': title,
      'artist_name': artist,
      if (duration != null) 'duration': '${duration.inSeconds}',
    });
    return json is Map<String, dynamic> ? _toLyrics(json) : null;
  }

  /// Looser match; takes the first result that has lyrics, synced first.
  Future<Lyrics?> _search(String title, String artist) async {
    final json = await _call('search', {
      'track_name': title,
      'artist_name': artist,
    });
    if (json is! List) return null;
    final hits = json.whereType<Map<String, dynamic>>();
    final best =
        hits.where((h) => h['syncedLyrics'] is String).firstOrNull ??
        hits.where((h) => h['plainLyrics'] is String).firstOrNull;
    return best == null ? null : _toLyrics(best);
  }

  Future<Object?> _call(String path, Map<String, String> query) async {
    try {
      final response = await http
          .get(Uri.https('lrclib.net', '/api/$path', query))
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return null;
      return jsonDecode(utf8.decode(response.bodyBytes));
    } catch (e) {
      debugPrint('Lyrics: $e');
      return null;
    }
  }

  static Lyrics? _toLyrics(Map<String, dynamic> json) {
    final synced = json['syncedLyrics'];
    final plain = json['plainLyrics'];
    final lines = synced is String ? parseLrc(synced) : const <LyricLine>[];
    if (lines.isEmpty && (plain is! String || plain.trim().isEmpty)) {
      return null;
    }
    return Lyrics(synced: lines, plain: plain is String ? plain : null);
  }
}
