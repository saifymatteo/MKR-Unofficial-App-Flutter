// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Tamil (`ta`).
class AppLocalizationsTa extends AppLocalizations {
  AppLocalizationsTa([String locale = 'ta']) : super(locale);

  @override
  String get listenNow => 'இப்போது கேளுங்கள்!';

  @override
  String get contentSection => 'பிரபல உள்ளடக்கம்';

  @override
  String get website => 'இணையதளம்';

  @override
  String get socialSection => 'சமூக ஊடகங்கள்';

  @override
  String get contactSection => 'எங்களைத் தொடர்புகொள்ள';

  @override
  String get email => 'மின்னஞ்சல்';

  @override
  String get location => 'இருப்பிடம்';

  @override
  String get extraSection => 'மேலும்';

  @override
  String get settings => 'அமைப்புகள்';

  @override
  String get notFound => '404: அச்சச்சோ, இங்கு எதுவும் இல்லை';

  @override
  String get play => 'இயக்கு';

  @override
  String get pause => 'இடைநிறுத்து';

  @override
  String get statusLoading => 'ஏற்றுகிறது';

  @override
  String get statusReady => 'தயார்';

  @override
  String get statusIdle => 'செயலற்றது';

  @override
  String get statusBuffering => 'இடையகப்படுத்துகிறது';

  @override
  String get statusError => 'பிழை';

  @override
  String get statusAudio => 'ஒலி';

  @override
  String get variousSong => 'பல்வேறு பாடல்கள்';

  @override
  String get variousArtist => 'பல்வேறு கலைஞர்கள்';

  @override
  String get sectionAppearance => 'தோற்றம்';

  @override
  String get theme => 'தீம்';

  @override
  String get themeLight => 'வெளிர்';

  @override
  String get themeDark => 'இருண்ட';

  @override
  String get language => 'மொழி';

  @override
  String get languageSystem => 'கணினி இயல்பு';

  @override
  String get sectionPlayback => 'இயக்கம்';

  @override
  String get streamSource => 'ஒலிபரப்பு மூலம்';

  @override
  String sourceFallback(String failed, String source) {
    return '$failed கிடைக்கவில்லை. $source மூலம் இயக்குகிறது.';
  }

  @override
  String get allSourcesFailed =>
      'எந்த ஒலிபரப்பு மூலத்தையும் அணுக முடியவில்லை. மீண்டும் முயல இயக்கு என்பதைத் தட்டவும்.';

  @override
  String get volume => 'ஒலியளவு';

  @override
  String get playerDisplay => 'இயக்கி காட்சி';

  @override
  String get displayLogo => 'MKR சின்னம்';

  @override
  String get displayCover => 'பாடல் அட்டை';

  @override
  String get displayWave => 'ஒலி அலை (நேர்)';

  @override
  String get displayWaveCircle => 'ஒலி அலை (வட்டம்)';

  @override
  String get displayLyrics => 'பாடல் வரிகள்';

  @override
  String get lyricsLoading => 'பாடல் வரிகளைத் தேடுகிறது…';

  @override
  String get lyricsNone => 'இந்தப் பாடலுக்கு வரிகள் இல்லை';

  @override
  String get mute => 'ஒலியடக்கு';

  @override
  String get unmute => 'ஒலி இயக்கு';
}
