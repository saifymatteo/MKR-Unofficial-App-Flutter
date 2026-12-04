import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:audio_service/audio_service.dart';

import 'audio_metadata.dart';
import 'radio_source.dart';

class AudioPlayerHandler extends BaseAudioHandler {
  final audioPlayer = AudioPlayer();
  final audioMetadata = AudioMetadata();

  late Timer timer;

  /// The source whose stream loaded. Metadata always comes from this source.
  RadioSource _source = radioSources.first;

  Future<void> initialisePlayer() async {
    // Broadcast that we're loading, and what controls are available.
    playbackState.add(
      playbackState.value.copyWith(
        controls: [MediaControl.play],
        processingState: AudioProcessingState.loading,
      ),
    );

    // Try each source in order; keep the first stream that loads.
    for (final source in radioSources) {
      try {
        await audioPlayer.setUrl(source.streamUrl);
        _source = source;
        debugPrint('Radio source: ${source.name}');
        break;
      } on PlayerException catch (e) {
        debugPrint('PlayerException (${source.name}): $e');
      } on PlayerInterruptedException catch (e) {
        debugPrint('PlayerInterruptedException (${source.name}): $e');
      }
    }

    // Broadcast that we've finished loading
    playbackState.add(
      playbackState.value.copyWith(processingState: AudioProcessingState.ready),
    );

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
      },
    );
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
