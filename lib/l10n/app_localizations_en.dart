// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get listenNow => 'Listen Now!';

  @override
  String get contentSection => 'Hot Content';

  @override
  String get website => 'Website';

  @override
  String get socialSection => 'Social Media';

  @override
  String get contactSection => 'Contact Us';

  @override
  String get email => 'Email';

  @override
  String get location => 'Location';

  @override
  String get extraSection => 'More';

  @override
  String get settings => 'Settings';

  @override
  String get notFound => '404: Oops, a dead end';

  @override
  String get play => 'Play';

  @override
  String get pause => 'Pause';

  @override
  String get statusLoading => 'Loading';

  @override
  String get statusReady => 'Ready';

  @override
  String get statusIdle => 'Idle';

  @override
  String get statusBuffering => 'Buffering';

  @override
  String get statusError => 'Error';

  @override
  String get statusAudio => 'Audio';

  @override
  String get variousSong => 'Various Song';

  @override
  String get variousArtist => 'Various Artist';

  @override
  String get sectionAppearance => 'Appearance';

  @override
  String get theme => 'Theme';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'System';

  @override
  String get sectionPlayback => 'Playback';

  @override
  String get streamSource => 'Stream source';

  @override
  String sourceFallback(String failed, String source) {
    return '$failed unavailable. Playing from $source.';
  }

  @override
  String get allSourcesFailed =>
      'No stream source is reachable. Tap Play to try again.';

  @override
  String get volume => 'Volume';

  @override
  String get playerDisplay => 'Player display';

  @override
  String get displayLogo => 'MKR logo';

  @override
  String get displayCover => 'Song cover';

  @override
  String get displayWave => 'Audio wave (flat)';

  @override
  String get displayWaveCircle => 'Audio wave (circular)';

  @override
  String get displayLyrics => 'Lyrics';

  @override
  String get lyricsLoading => 'Looking for lyrics…';

  @override
  String get lyricsNone => 'No lyrics for this song';

  @override
  String get mute => 'Mute';

  @override
  String get unmute => 'Unmute';
}
