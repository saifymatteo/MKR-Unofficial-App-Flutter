// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Malay (`ms`).
class AppLocalizationsMs extends AppLocalizations {
  AppLocalizationsMs([String locale = 'ms']) : super(locale);

  @override
  String get listenNow => 'Dengar Sekarang!';

  @override
  String get contentSection => 'Kandungan Hangat';

  @override
  String get website => 'Laman Web';

  @override
  String get socialSection => 'Media Sosial';

  @override
  String get contactSection => 'Hubungi Kami';

  @override
  String get email => 'E-mel';

  @override
  String get location => 'Lokasi';

  @override
  String get extraSection => 'Lain-lain';

  @override
  String get settings => 'Tetapan';

  @override
  String get notFound => '404: Alamak, jalan mati';

  @override
  String get play => 'Main';

  @override
  String get pause => 'Jeda';

  @override
  String get statusLoading => 'Memuatkan';

  @override
  String get statusReady => 'Sedia';

  @override
  String get statusIdle => 'Melahu';

  @override
  String get statusBuffering => 'Menimbal';

  @override
  String get statusError => 'Ralat';

  @override
  String get statusAudio => 'Audio';

  @override
  String get variousSong => 'Pelbagai Lagu';

  @override
  String get variousArtist => 'Pelbagai Artis';

  @override
  String get sectionAppearance => 'Paparan';

  @override
  String get theme => 'Tema';

  @override
  String get themeLight => 'Cerah';

  @override
  String get themeDark => 'Gelap';

  @override
  String get language => 'Bahasa';

  @override
  String get languageSystem => 'Ikut sistem';

  @override
  String get sectionPlayback => 'Main Balik';

  @override
  String get streamSource => 'Sumber strim';

  @override
  String sourceFallback(String failed, String source) {
    return '$failed tidak tersedia. Dimainkan dari $source.';
  }

  @override
  String get allSourcesFailed =>
      'Tiada sumber strim boleh dicapai. Tekan Main untuk cuba lagi.';

  @override
  String get volume => 'Kelantangan';

  @override
  String get playerDisplay => 'Paparan pemain';

  @override
  String get displayLogo => 'Logo MKR';

  @override
  String get displayCover => 'Kulit lagu';

  @override
  String get displayWave => 'Gelombang audio (rata)';

  @override
  String get displayWaveCircle => 'Gelombang audio (bulat)';

  @override
  String get displayLyrics => 'Lirik';

  @override
  String get lyricsLoading => 'Mencari lirik…';

  @override
  String get lyricsNone => 'Tiada lirik untuk lagu ini';

  @override
  String get mute => 'Senyap';

  @override
  String get unmute => 'Nyahsenyap';
}
