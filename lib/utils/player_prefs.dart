import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What the player page shows behind the banner.
/// `wave` is the flat wave; its name stays so saved picks still load.
enum PlayerDisplay { logo, cover, wave, circle, lyrics }

/// Saved player settings: the display mode and the volume.
class PlayerPrefs {
  PlayerPrefs._();

  static const _displayKey = 'player_display';
  static const _volumeKey = 'player_volume';

  static final display = ValueNotifier(PlayerDisplay.logo);

  /// 0 = silent, 1 = full. The audio handler applies every change.
  static final volume = ValueNotifier(1.0);

  static Future<void> load() async {
    final prefs = SharedPreferencesAsync();
    final name = await prefs.getString(_displayKey);
    display.value = PlayerDisplay.values.firstWhere(
      (d) => d.name == name,
      orElse: () => PlayerDisplay.logo,
    );
    volume.value = (await prefs.getDouble(_volumeKey) ?? 1.0).clamp(0.0, 1.0);
  }

  static Future<void> setDisplay(PlayerDisplay value) async {
    display.value = value;
    await SharedPreferencesAsync().setString(_displayKey, value.name);
  }

  /// Call while dragging; call [saveVolume] when the drag ends.
  static void setVolume(double value) => volume.value = value.clamp(0.0, 1.0);

  static Future<void> saveVolume() =>
      SharedPreferencesAsync().setDouble(_volumeKey, volume.value);

  /// The level to return to on unmute.
  static double _beforeMute = 1.0;

  /// Mutes, or restores the level from before the mute.
  static Future<void> toggleMute() {
    if (volume.value > 0) {
      _beforeMute = volume.value;
      volume.value = 0;
    } else {
      volume.value = _beforeMute > 0 ? _beforeMute : 1.0;
    }
    return saveVolume();
  }
}
