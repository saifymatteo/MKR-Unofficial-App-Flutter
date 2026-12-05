import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ms.dart';
import 'app_localizations_ta.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ms'),
    Locale('ta'),
    Locale('zh'),
  ];

  /// Drawer: home screen
  ///
  /// In en, this message translates to:
  /// **'Listen Now!'**
  String get listenNow;

  /// Drawer section header
  ///
  /// In en, this message translates to:
  /// **'Hot Content'**
  String get contentSection;

  /// Drawer: MKR website
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get website;

  /// Drawer section header
  ///
  /// In en, this message translates to:
  /// **'Social Media'**
  String get socialSection;

  /// Drawer section header
  ///
  /// In en, this message translates to:
  /// **'Contact Us'**
  String get contactSection;

  /// Drawer: email MKR
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// Drawer: map to the MKR office
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get location;

  /// Drawer section header
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get extraSection;

  /// Drawer item and Settings screen title
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// Unknown route
  ///
  /// In en, this message translates to:
  /// **'404: Oops, a dead end'**
  String get notFound;

  /// Play button
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// Pause button
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// Player status
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get statusLoading;

  /// Player status
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get statusReady;

  /// Player status
  ///
  /// In en, this message translates to:
  /// **'Idle'**
  String get statusIdle;

  /// Player status
  ///
  /// In en, this message translates to:
  /// **'Buffering'**
  String get statusBuffering;

  /// Player status
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get statusError;

  /// Status prefix before a stream source is known
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get statusAudio;

  /// Shown when the song title is unknown
  ///
  /// In en, this message translates to:
  /// **'Various Song'**
  String get variousSong;

  /// Shown when the artist is unknown
  ///
  /// In en, this message translates to:
  /// **'Various Artist'**
  String get variousArtist;

  /// Settings section header
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get sectionAppearance;

  /// Settings row: light, dark, or follow the system
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// Settings row
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// Language option: follow the device language
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get languageSystem;

  /// Settings section header
  ///
  /// In en, this message translates to:
  /// **'Playback'**
  String get sectionPlayback;

  /// Settings row: MKR or FastCast server
  ///
  /// In en, this message translates to:
  /// **'Stream source'**
  String get streamSource;

  /// Toast when a stream source fails and the app falls back
  ///
  /// In en, this message translates to:
  /// **'{failed} unavailable. Playing from {source}.'**
  String sourceFallback(String failed, String source);

  /// Toast when every stream source fails
  ///
  /// In en, this message translates to:
  /// **'No stream source is reachable. Tap Play to try again.'**
  String get allSourcesFailed;

  /// Volume slider label
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get volume;

  /// Settings row: what the player page shows
  ///
  /// In en, this message translates to:
  /// **'Player display'**
  String get playerDisplay;

  /// Player display option
  ///
  /// In en, this message translates to:
  /// **'MKR logo'**
  String get displayLogo;

  /// Player display option
  ///
  /// In en, this message translates to:
  /// **'Song cover'**
  String get displayCover;

  /// Player display option
  ///
  /// In en, this message translates to:
  /// **'Audio wave (flat)'**
  String get displayWave;

  /// No description provided for @displayWaveCircle.
  ///
  /// In en, this message translates to:
  /// **'Audio wave (circular)'**
  String get displayWaveCircle;

  /// No description provided for @displayLyrics.
  ///
  /// In en, this message translates to:
  /// **'Lyrics'**
  String get displayLyrics;

  /// No description provided for @lyricsLoading.
  ///
  /// In en, this message translates to:
  /// **'Looking for lyrics…'**
  String get lyricsLoading;

  /// No description provided for @lyricsNone.
  ///
  /// In en, this message translates to:
  /// **'No lyrics for this song'**
  String get lyricsNone;

  /// Volume icon tooltip
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get mute;

  /// Volume icon tooltip
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get unmute;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ms', 'ta', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ms':
      return AppLocalizationsMs();
    case 'ta':
      return AppLocalizationsTa();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
