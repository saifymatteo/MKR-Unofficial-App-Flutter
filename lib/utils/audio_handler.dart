import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart' hide AudioMetadata;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'audio_metadata.dart';
import 'player_prefs.dart';
import 'radio_source.dart';

/// FFT magnitudes (0..1, low to high pitch) of what plays now.
/// The player page draws the audio wave from it.
Stream<Float32List> get audioSpectrum => SoLoud
    .instance
    .audioVisualizationEvents
    .map((data) => data.fftData)
    .where((fft) => fft != null)
    .cast<Float32List>();

/// Plays the radio with flutter_soloud. audio_service shows the controls in
/// the notification and on the lock screen, and audio_session handles calls
/// and unplugged headphones, as in flutter_soloud's background audio example.
///
/// A live stream cannot pause: pause closes the connection, and play opens a
/// new one, so playback always resumes at the live point.
class AudioPlayerHandler extends BaseAudioHandler {
  final _soloud = SoLoud.instance;
  final audioMetadata = AudioMetadata();

  late Timer timer;

  /// The stream source: Play, song info and Settings all use this one.
  /// It is saved across restarts. When it fails, the source that works
  /// replaces it, so audio and song info always come from the same place.
  RadioSource _pick = radioSources.first;

  /// True while a source loads or fails over; stream drops then are ignored.
  bool _busy = false;

  static const _connectTimeout = Duration(seconds: 10);

  http.Client? _client;
  StreamSubscription<List<int>>? _subscription;
  AudioSource? _sound;

  /// Only set on Android and iOS, where audio_session has an effect.
  AudioSession? _session;
  bool _resumeAfterInterruption = false;

  Future<void> initialisePlayer() async {
    // Broadcast that we're loading, and what controls are available.
    playbackState.add(
      playbackState.value.copyWith(
        controls: [MediaControl.play],
        processingState: AudioProcessingState.loading,
      ),
    );

    await _soloud.init(channels: Channels.stereo);
    try {
      _soloud
        ..setVisualizationEnabled(true, kind: VisualizationKind.fft)
        ..setFftSmoothing(0.8);
    } on Exception catch (e) {
      // The wave falls back to its built-in motion.
      debugPrint('Audio visualization unavailable: $e');
    }

    // The banner's slider writes PlayerPrefs.volume.
    _soloud.setGlobalVolume(PlayerPrefs.volume.value);
    PlayerPrefs.volume.addListener(
      () => _soloud.setGlobalVolume(PlayerPrefs.volume.value),
    );

    await _setUpSession();

    // No audio until the user presses Play.
    final saved = await _savedSource();
    _pick = saved ?? radioSources.first;
    customState.add(_pick);
    // First launch: find a working source in the background, quietly.
    if (saved == null) unawaited(_pickFirstWorking());
    playbackState.add(
      playbackState.value.copyWith(processingState: AudioProcessingState.ready),
    );

    periodicUpdateMetadata();
  }

  Future<void> _setUpSession() async {
    final mobile =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    if (!mobile) return;
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
    _session = session;

    // Headphones unplugged: pause, as other players do.
    session.becomingNoisyEventStream.listen((_) => pause());

    session.interruptionEventStream.listen((event) {
      final playing = playbackState.value.playing;
      if (event.begin) {
        switch (event.type) {
          case AudioInterruptionType.duck:
            _soloud.fadeGlobalVolume(
              PlayerPrefs.volume.value * 0.2,
              const Duration(milliseconds: 300),
            );
          case AudioInterruptionType.pause:
          case AudioInterruptionType.unknown:
            _resumeAfterInterruption = playing;
            if (playing) pause();
        }
      } else {
        switch (event.type) {
          case AudioInterruptionType.duck:
            _soloud.fadeGlobalVolume(
              PlayerPrefs.volume.value,
              const Duration(milliseconds: 300),
            );
          case AudioInterruptionType.pause:
            if (_resumeAfterInterruption) play();
            _resumeAfterInterruption = false;
          case AudioInterruptionType.unknown:
            _resumeAfterInterruption = false;
        }
      }
    });
  }

  /// Plays the first source that works, trying them in failover order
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
      if (await _open(source)) {
        debugPrint('Radio source: ${source.name}');
        if (source != _pick) await _savePick(source);
        if (failed.isNotEmpty) {
          customEvent.add(SourceFallback(failed, source.label));
        }
        playbackState.add(
          playbackState.value.copyWith(
            playing: true,
            controls: [MediaControl.pause],
            processingState: AudioProcessingState.ready,
          ),
        );
        return true;
      }
      failed.add(source.label);
    }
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

  /// Connects to [source], waits for its first audio bytes, then plays.
  /// Returns false when the source does not answer.
  Future<bool> _open(RadioSource source) async {
    await _disconnect();
    final client = http.Client();
    _client = client;
    final firstChunk = Completer<bool>();
    try {
      final request = http.Request('GET', Uri.parse(source.streamUrl));
      final response = await client.send(request).timeout(_connectTimeout);
      if (response.statusCode != 200) {
        throw http.ClientException('HTTP ${response.statusCode}');
      }
      _sound = _soloud.setBufferStream(
        // Frees audio once played, so a stream can run for hours.
        bufferingType: BufferingType.released,
        bufferingTimeNeeds: 2,
        format: BufferType.auto,
        channels: Channels.stereo,
        onBuffering: (buffering, _, _) => playbackState.add(
          playbackState.value.copyWith(
            processingState: buffering
                ? AudioProcessingState.buffering
                : AudioProcessingState.ready,
          ),
        ),
      );
      _subscription = response.stream.listen(
        (chunk) {
          if (!firstChunk.isCompleted) firstChunk.complete(true);
          final sound = _sound;
          if (sound == null) return;
          try {
            _soloud.addAudioDataStream(
              sound,
              chunk is Uint8List ? chunk : Uint8List.fromList(chunk),
            );
          } on Exception catch (e) {
            _dropped(source, e);
          }
        },
        onError: (Object e) => firstChunk.isCompleted
            ? _dropped(source, e)
            : firstChunk.complete(false),
        onDone: () => firstChunk.isCompleted
            ? _dropped(source, 'connection closed')
            : firstChunk.complete(false),
        cancelOnError: true,
      );
      final answered = await firstChunk.future.timeout(
        _connectTimeout,
        onTimeout: () => false,
      );
      if (!answered) throw http.ClientException('no audio received');
      _soloud.play(_sound!);
      return true;
    } on Object catch (e) {
      debugPrint('Stream error (${source.name}): $e');
      await _disconnect();
      return false;
    }
  }

  /// Closes the connection and frees the audio buffer.
  Future<void> _disconnect() async {
    await _subscription?.cancel();
    _subscription = null;
    _client?.close();
    _client = null;
    final sound = _sound;
    _sound = null;
    if (sound != null) await _soloud.disposeSource(sound);
  }

  /// The stream of [source] stopped while it played.
  void _dropped(RadioSource source, Object reason) {
    debugPrint('Stream dropped on ${source.name}: $reason');
    _failover();
  }

  /// The current stream dropped: move to the next source and keep playing.
  Future<void> _failover() async {
    if (_busy) return;
    final next = nextSource(radioSources, _pick);
    await _loadFrom(next);
  }

  static const _sourceKey = 'radio_source';

  /// The saved source, or null when none is saved yet (first launch).
  Future<RadioSource?> _savedSource() async {
    final name = await SharedPreferencesAsync().getString(_sourceKey);
    return radioSources.where((s) => s.name == name).firstOrNull;
  }

  /// Makes [source] the stream source: saved, shown in Settings, and used
  /// for song info.
  Future<void> _savePick(RadioSource source) async {
    _pick = source;
    customState.add(source);
    await SharedPreferencesAsync().setString(_sourceKey, source.name);
    unawaited(_updateMetadata());
  }

  /// Saves the first source whose stream answers, without playing it.
  /// Skipped if a source gets saved meanwhile (Play or Settings).
  Future<void> _pickFirstWorking() async {
    for (final source in radioSources) {
      if (!await _answers(source)) continue;
      if (await _savedSource() == null) await _savePick(source);
      return;
    }
  }

  /// True when [source]'s stream sends audio. Closes the connection again.
  Future<bool> _answers(RadioSource source) async {
    final client = http.Client();
    try {
      final request = http.Request('GET', Uri.parse(source.streamUrl));
      final response = await client.send(request).timeout(_connectTimeout);
      if (response.statusCode != 200) return false;
      await response.stream.first.timeout(_connectTimeout);
      return true;
    } on Object catch (e) {
      debugPrint('Probe (${source.name}): $e');
      return false;
    } finally {
      client.close();
    }
  }

  /// The user picked [next] in Settings. While playing, switch to it now.
  /// While paused, check it. Either way, if it fails, the source that works
  /// replaces it again and the toast says so.
  Future<void> setSource(RadioSource next) async {
    if (_busy || next == _pick) return;
    await _savePick(next);
    if (playbackState.value.playing) {
      await _loadFrom(next);
      return;
    }
    _busy = true;
    try {
      final failed = <String>[];
      for (final source in failoverOrder(radioSources, next)) {
        if (await _answers(source)) {
          if (source != _pick) await _savePick(source);
          if (failed.isNotEmpty) {
            customEvent.add(SourceFallback(failed, source.label));
          }
          return;
        }
        failed.add(source.label);
      }
      customEvent.add(const AllSourcesFailed());
    } finally {
      _busy = false;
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

  /// Song info comes from the stream source, the same one that plays.
  Future<void> _updateMetadata() async {
    final item = await audioMetadata.fetch(_pick);
    if (item != mediaItem.value) mediaItem.add(item);
  }

  void periodicUpdateMetadata() {
    _updateMetadata();
    timer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _updateMetadata(),
    );
  }

  void destroyTimer() {
    timer.cancel();
  }

  @override
  Future<void> play() async {
    if (_busy || playbackState.value.playing) return;
    await _session?.setActive(true);
    playbackState.add(
      playbackState.value.copyWith(
        processingState: AudioProcessingState.loading,
      ),
    );
    // A failed source is replaced by the one that works, so the
    // fallback toast shows once, not on every Play.
    await _loadFrom(_pick);
  }

  @override
  Future<void> pause() async {
    await _disconnect();
    playbackState.add(
      playbackState.value.copyWith(
        playing: false,
        controls: [MediaControl.play],
        processingState: AudioProcessingState.ready,
      ),
    );
  }

  @override
  Future<void> stop() async {
    await _disconnect();
    await _session?.setActive(false);
    playbackState.add(
      playbackState.value.copyWith(
        playing: false,
        controls: [MediaControl.play],
        processingState: AudioProcessingState.idle,
      ),
    );
  }

  @override
  Future<void> onTaskRemoved() async {
    if (!playbackState.value.playing) await stop();
  }
}
