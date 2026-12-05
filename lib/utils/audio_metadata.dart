import 'dart:convert';

import 'package:audio_service/audio_service.dart';

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:http/http.dart' as http;

import 'radio_source.dart';

/// Fetches "now playing" for a [RadioSource]. Mobile, desktop and web share
/// this one path; audio_service forwards the result to the notification,
/// lock screen or browser Media Session.
class AudioMetadata {
  static final fallbackItem = MediaItem(
    id: 'fallback',
    title: kUnknownTitle,
    isLive: true,
  );

  Future<MediaItem> fetch(RadioSource source) async {
    try {
      final response = await http
          .get(Uri.parse(source.metadataUrl))
          .timeout(const Duration(seconds: 8));
      if (response.statusCode == 200) {
        final item = source.parse(jsonDecode(response.body));
        if (item != null) return await _sharperArt(item);
      } else {
        debugPrint('Metadata ${source.name}: HTTP ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Metadata ${source.name}: $e');
    }
    return fallbackItem;
  }

  /// Covers smaller than this many pixels wide count as thumbnails.
  static const _minArtWidth = 300;

  /// Swaps a thumbnail-sized cover for [kArtAlt] when there is one. The
  /// check loads the image through Flutter's image cache, so the player
  /// page shows it later without a second download.
  Future<MediaItem> _sharperArt(MediaItem item) async {
    final art = item.artUri, alt = item.extras?[kArtAlt];
    if (art == null || alt is! String) return item;
    final width = await _imageWidth(NetworkImage(art.toString()));
    if (width != null && width >= _minArtWidth) return item;
    return item.copyWith(artUri: Uri.tryParse(alt));
  }

  /// The image's width in pixels, or null if it fails to load in time.
  static Future<int?> _imageWidth(ImageProvider image) {
    final done = Completer<int?>();
    final stream = image.resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (info, _) {
        if (!done.isCompleted) done.complete(info.image.width);
      },
      onError: (_, _) {
        if (!done.isCompleted) done.complete(null);
      },
    );
    stream.addListener(listener);
    return done.future
        .timeout(const Duration(seconds: 8), onTimeout: () => null)
        .whenComplete(() => stream.removeListener(listener));
  }
}
