import 'dart:convert';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'radio_source.dart';

/// Fetches "now playing" for a [RadioSource]. Mobile, desktop and web share
/// this one path; audio_service forwards the result to the notification,
/// lock screen or browser Media Session.
class AudioMetadata {
  static final fallbackItem = MediaItem(
    id: 'fallback',
    title: 'Various Song',
    artist: 'Various Artist',
    isLive: true,
  );

  Future<MediaItem> fetch(RadioSource source) async {
    try {
      final response = await http
          .get(Uri.parse(source.metadataUrl))
          .timeout(const Duration(seconds: 8));
      if (response.statusCode == 200) {
        final item = source.parse(jsonDecode(response.body));
        if (item != null) return item;
      } else {
        debugPrint('Metadata ${source.name}: HTTP ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Metadata ${source.name}: $e');
    }
    return fallbackItem;
  }
}
