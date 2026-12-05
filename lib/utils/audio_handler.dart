import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:audio_service/audio_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio_metadata.dart';
import 'player_prefs.dart';
import 'radio_source.dart';

class AudioPlayerHandler extends BaseAudioHandler {
  final audioPlayer = AudioPlayer();
  final audioMetadata = AudioMetadata();

  late Timer timer;

  /// The source whose stream loaded. Metadata always comes from this source.
  RadioSource _source = radioSources.first;
  bool _hasSource = false;

  /// True while a source loads or fails over; stream errors then are ignored.
  bool _busy = false;

  Future<void> initialisePlayer() async {
    // Broadcast that we're loading, and what controls are available.
    playbackState.add(
      playbackState.value.copyWith(
        controls: [MediaControl.play],
        processingState: AudioProcessingState.loading,
      ),
    );

    // The banner's slider writes PlayerPrefs.volume; apply it here so the
    // setting reaches every platform's player.
    unawaited(audioPlayer.setVolume(PlayerPrefs.volume.value));
    PlayerPrefs.volume.addListener(
      () => audioPlayer.setVolume(PlayerPrefs.volume.value),
    );

    await _loadFrom(await _savedSource());

    periodicUpdateMetadata();

    audioPlayer.playbackEventStream.listen(
      (event) {},
      onError: (Object e, StackTrace st) {
        if (e is PlatformException) {
          debugPrint('Error code: ${e.code}');
          debugPrint('Error message: ${e.message}');
          debugPrint('AudioSource index: ${e.details?["index"]}');
        } else {
          debugPrint('An error occurred: $e');
        }
        _failover();
      },
    );

    // A live stream that "completes" has dropped.
    audioPlayer.processingStateStream.listen((state) {
      if (state == ProcessingState.completed) _failover();
    });
  }

  /// Loads the first source that works, trying them in failover order
  /// starting at [first]. Returns false when every source fails.
  Future<bool> _loadFrom(RadioSource first) async {
    _busy = true;
    try {
      return await _tryEach(first);
    } finally {
      _busy = false;
    }
  }

  Future<bool> _tryEach(RadioSource first) async {
    final failed = <String>[];
    for (final source in failoverOrder(radioSources, first)) {
      customState.add(source);
      try {
        await audioPlayer.setUrl(source.streamUrl);
        _source = source;
        _hasSource = true;
        debugPrint('Radio source: ${source.name}');
        if (failed.isNotEmpty) {
          customEvent.add(SourceFallback(failed, source.label));
        }
        playbackState.add(
          playbackState.value.copyWith(
            processingState: AudioProcessingState.ready,
          ),
        );
        return true;
      } on PlayerException catch (e) {
        debugPrint('PlayerException (${source.name}): $e');
        failed.add(source.label);
      } on PlayerInterruptedException catch (e) {
        debugPrint('PlayerInterruptedException (${source.name}): $e');
        failed.add(source.label);
      }
    }
    _hasSource = false;
    customEvent.add(const AllSourcesFailed());
    playbackState.add(
      playbackState.value.copyWith(
        playing: false,
        controls: [MediaControl.play],
        processingState: AudioProcessingState.error,
      ),
    );
    return false;
  }

  /// The current stream dropped: move to the next source and keep playing.
  Future<void> _failover() async {
    if (_busy) return;
    final wasPlaying = playbackState.value.playing;
    final next = nextSource(radioSources, _source);
    debugPrint('Stream dropped on ${_source.name}, trying ${next.name}');
    if (await _loadFrom(next)) {
      await _updateMetadata();
      if (wasPlaying) unawaited(audioPlayer.play());
    }
  }

  static const _sourceKey = 'radio_source';

  /// The user's last pick, or the first source.
  Future<RadioSource> _savedSource() async {
    final prefs = SharedPreferencesAsync();
    final name = await prefs.getString(_sourceKey);
    return radioSources.firstWhere(
      (s) => s.name == name,
      orElse: () => radioSources.first,
    );
  }

  /// The user picked [next] in Settings. Remember it, and keep playing.
  Future<void> setSource(RadioSource next) async {
    if (_busy || next == _source) return;
    final wasPlaying = playbackState.value.playing;
    await SharedPreferencesAsync().setString(_sourceKey, next.name);
    await audioPlayer.stop();
    if (await _loadFrom(next)) {
      await _updateMetadata();
      if (wasPlaying) unawaited(audioPlayer.play());
    }
  }

  @override
  Future<dynamic> customAction(
    String name, [
    Map<String, dynamic>? extras,
  ]) async {
    if (name != 'setSource') return;
    final source = radioSources.where((s) => s.name == extras?['name']);
    if (source.isNotEmpty) await setSource(source.first);
  }

  Future<void> _updateMetadata() async {
    final item = await audioMetadata.fetch(_source);
    if (item != mediaItem.value) mediaItem.add(item);
  }

  void periodicUpdateMetadata() {
    _updateMetadata();
    timer = Timer.periodic(const Duration(seconds: 10), (timer) async {
      await _updateMetadata();

      // Jump to the latest stream position every 10 seconds
      if (!playbackState.value.playing) {
        await audioPlayer.seek(null);
      }
    });
  }

  void destroyTimer() {
    timer.cancel();
  }

  // Play the audio
  @override
  Future<void> play() async {
    // Every source failed earlier: retry them all before playing.
    if (!_hasSource && !await _loadFrom(radioSources.first)) return;
    await _updateMetadata();
    playbackState.add(
      playbackState.value.copyWith(
        playing: true,
        controls: [MediaControl.pause],
      ),
    );
    await audioPlayer.play();
  }

  // Pause the audio
  @override
  Future<void> pause() async {
    playbackState.add(
      playbackState.value.copyWith(
        playing: false,
        controls: [MediaControl.play],
      ),
    );
    await audioPlayer.pause();
  }

  @override
  Future<void> stop() async {
    playbackState.add(
      playbackState.value.copyWith(processingState: AudioProcessingState.idle),
    );
    await audioPlayer.stop();
  }

  @override
  Future<void> onTaskRemoved() async {
    if (!playbackState.value.playing) {
      await audioPlayer.stop();
    }
  }
}
