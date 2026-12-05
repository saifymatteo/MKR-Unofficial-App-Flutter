import 'package:adaptive_theme/adaptive_theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'l10n/app_localizations.dart';
import 'utils/app_locale.dart';
import 'utils/player_prefs.dart';
import 'utils/radio_source.dart';
import 'components/drawer.dart';
import 'components/page_transitions.dart';
import 'components/toast.dart';

import 'package:audio_service/audio_service.dart';

import 'utils/constant.dart';

import 'package:google_fonts/google_fonts.dart';

import 'utils/audio_handler.dart';

import 'dart:async';

import 'screens/main_screen.dart';

import 'package:flutter/services.dart';
import 'package:desktop_window/desktop_window.dart';

import 'dart:io';

late AudioHandler _audioHandler;

/// The app's page navigator. The sidebar sits outside it (see [AppShell]),
/// so it navigates through this key, and toasts use its overlay.
final appNavigator = GlobalKey<NavigatorState>();

/// Android and iOS. The web check comes first, because Platform throws on web.
final _isMobile = !kIsWeb && (Platform.isAndroid || Platform.isIOS);

void _showMessage(Object? event) {
  final navigator = appNavigator.currentState;
  if (navigator == null) {
    // The app is not on screen yet (startup): retry after the first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => _showMessage(event));
    return;
  }
  final l10n = AppLocalizations.of(navigator.context);
  final text = switch (event) {
    SourceFallback(:final failed, :final source) => l10n.sourceFallback(
      failed.join(', '),
      source,
    ),
    AllSourcesFailed() => l10n.allSourcesFailed,
    _ => '$event',
  };
  showToast(navigator.overlay!, text);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Show the loading screen at once; the setup below can take seconds.
  final savedTheme = await AdaptiveTheme.getThemeMode();
  runApp(_LoadingScreen(dark: _isDark(savedTheme)));

  final playerHandler = AudioPlayerHandler();
  playerHandler.customEvent.listen(_showMessage);
  // Load the saved volume first, so the player starts at that level.
  await PlayerPrefs.load();
  await playerHandler.initialisePlayer();

  _audioHandler = await AudioService.init(
    builder: () => playerHandler,
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.saifymatteo.mkr_flutter.channel.audio',
      androidNotificationChannelName: 'Radio Playback',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
      androidNotificationChannelDescription: 'Lagu indie lokal hangat',
      androidNotificationClickStartsActivity: true,
      androidResumeOnClick: true,
    ),
  );

  // For Web
  if (kIsWeb) {
    // TODO:
  }
  // For Desktop Platform
  else if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    await DesktopWindow.setMinWindowSize(const Size(360, 640));
    await DesktopWindow.setMaxWindowSize(const Size(720, 1280));
  }
  // For Mobile Platform
  else if (Platform.isAndroid || Platform.isIOS) {
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  }

  await AppLocale.load();

  runApp(MyApp(savedTheme: savedTheme));
}

bool _isDark(AdaptiveThemeMode? mode) => switch (mode) {
  AdaptiveThemeMode.dark => true,
  AdaptiveThemeMode.system =>
    WidgetsBinding.instance.platformDispatcher.platformBrightness ==
        Brightness.dark,
  _ => false,
};

/// Shown while the app starts: the logo and a spinner on the theme colour.
class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen({required this.dark});

  final bool dark;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: dark ? const Color(0xFF141218) : const Color(0xFFFEF7FF),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Image(
              image: AssetImage('images/MKR-logo-long-blue.png'),
              width: 200,
            ),
            const SizedBox(height: 32),
            SizedBox.square(
              dimension: 28,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: kMKRColorMain,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.savedTheme});

  final AdaptiveThemeMode? savedTheme;

  @override
  Widget build(BuildContext context) {
    return AdaptiveTheme(
      light: ThemeData(
        brightness: Brightness.light,
        pageTransitionsTheme: appPageTransitions(),
        primaryColor: kMKRColorMain,
        textTheme: GoogleFonts.poppinsTextTheme(Theme.of(context).textTheme),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          foregroundColor: Colors.white,
        ),
      ),
      dark: ThemeData(
        brightness: Brightness.dark,
        pageTransitionsTheme: appPageTransitions(),
        primaryColor: kMKRColorMain,
        textTheme: GoogleFonts.poppinsTextTheme(
          Theme.of(context).textTheme.apply(bodyColor: Colors.white),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          foregroundColor: Colors.white,
        ),
      ),
      initial: savedTheme ?? AdaptiveThemeMode.system,
      builder: (lightTheme, darkTheme) => ValueListenableBuilder(
        valueListenable: AppLocale.notifier,
        builder: (context, locale, _) => MaterialApp(
          navigatorKey: appNavigator,
          // The sidebar lives here, outside the pages, so a page change
          // animates only the page.
          builder: (context, pages) => AppShell(child: pages!),
          // Phones have little room for the name; wider platforms show it in full.
          title: _isMobile ? 'MKR Unofficial' : 'MyKampus Radio Unofficial',
          theme: lightTheme,
          darkTheme: darkTheme,
          locale: locale,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          routes: {
            Screen.home: (context) => MainScreen(
              audioHandler: _audioHandler,
              title: 'MyKampus Radio',
              route: Screen.home,
            ),
            Screen.settingsScreen: (context) => MainScreen(
              audioHandler: _audioHandler,
              title: AppLocalizations.of(context).settings,
              route: Screen.settingsScreen,
            ),
          },
        ),
      ),
    );
  }
}

class Screen {
  static const home = '/';
  static const lamanWebScreen = '/laman-web';
  static const myKampusTvScreen = '/my-kampus-tv';
  static const socmedFacebookScreen = '/social-facebook';
  static const socmedTwitterScreen = '/social-twitter';
  static const socmedInstagramScreen = '/social-instagram';
  static const socmedTikTokScreen = '/social-tiktok';
  static const telephoneScreen = '/social-telephone';
  static const whatsappScreen = '/contact-whatsapp';
  static const lokasiScreen = '/location';
  static const settingsScreen = '/setting';
}
