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

  /// The user's pick in Settings, saved across restarts. Play starts here.
  RadioSource _pick = radioSources.first;

  /// The source that plays now. It differs from [_pick] after a fallback.
  RadioSource _source = radioSources.first;
  bool _hasSource = false;

  /// Where song info comes from first: what plays, else the user's pick.
  RadioSource get _current => _hasSource ? _source : _pick;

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

    // No connection until the user presses Play: a startup probe made every
    // launch slow and showed the fallback toast each time.
    _pick = await _savedSource();
    customState.add(_pick);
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
        _source = source;
        _hasSource = true;
        debugPrint('Radio source: ${source.name}');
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
    final next = nextSource(radioSources, _source);
    if (await _loadFrom(next)) await _updateMetadata();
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

  /// The user picked [next] in Settings. Always save it, even when it is
  /// already the source that plays (after a fallback), so the next launch
  /// starts there. While playing, switch to it now.
  Future<void> setSource(RadioSource next) async {
    _pick = next;
    customState.add(next);
    await SharedPreferencesAsync().setString(_sourceKey, next.name);
    if (_busy) return;
    if (playbackState.value.playing && next != _source) {
      await _loadFrom(next);
    } else if (!playbackState.value.playing) {
      _hasSource = false;
    }
    await _updateMetadata();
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

  /// Song info comes from the playing source (or the pick). If that source
  /// has none, the next one's is shown, so a paused app still shows the
  /// song while one server is down.
  Future<void> _updateMetadata() async {
    var item = AudioMetadata.fallbackItem;
    for (final source in failoverOrder(radioSources, _current)) {
      item = await audioMetadata.fetch(source);
      if (!identical(item, AudioMetadata.fallbackItem)) break;
    }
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
    // Start from the user's pick; after a fallback, stay on the fallback
    // so the toast shows only once per session.
    if (await _loadFrom(_current)) {
      await _updateMetadata();
    }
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
