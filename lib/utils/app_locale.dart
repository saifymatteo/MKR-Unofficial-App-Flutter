import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The user's language pick. null means "follow the device".
/// The app falls back to English when the device language is not supported.
class AppLocale {
  AppLocale._();

  static const _key = 'app_locale';

  static final notifier = ValueNotifier<Locale?>(null);

  static Future<void> load() async {
    final code = await SharedPreferencesAsync().getString(_key);
    notifier.value = code == null ? null : Locale(code);
  }

  static Future<void> set(Locale? locale) async {
    notifier.value = locale;
    final prefs = SharedPreferencesAsync();
    if (locale == null) {
      await prefs.remove(_key);
    } else {
      await prefs.setString(_key, locale.languageCode);
    }
  }
}
