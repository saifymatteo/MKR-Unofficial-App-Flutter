import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What the player page shows behind the banner.
enum PlayerDisplay { logo, cover, wave }

/// Saved player settings: the display mode and the volume.
class PlayerPrefs {
  PlayerPrefs._();

  static const _displayKey = 'player_display';
  static const _volumeKey = 'player_volume';

  static final display = ValueNotifier(PlayerDisplay.cover);

  /// 0 = silent, 1 = full. The audio handler applies every change.
  static final volume = ValueNotifier(1.0);

  static Future<void> load() async {
    final prefs = SharedPreferencesAsync();
    final name = await prefs.getString(_displayKey);
    display.value = PlayerDisplay.values.firstWhere(
      (d) => d.name == name,
      orElse: () => PlayerDisplay.cover,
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
}
