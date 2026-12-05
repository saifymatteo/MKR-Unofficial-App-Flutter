# MyKampus Radio Unofficial (MKR Unofficial)

![Demo](github/demo.gif)

An unofficial player for [MyKampus Radio](https://www.mykampusradio.com/) (MKR), built with Flutter so it runs on many platforms.

<a href='https://play.google.com/store/apps/details?id=com.saifymatteo.mkr_flutter&pcampaignid=pcampaignidMKT-Other-global-all-co-prtnr-py-PartBadge-Mar2515-1'><img alt='Get it on Google Play' src='https://play.google.com/intl/en_us/badges/static/images/badges/en_badge_web_generic.png' width=300 /></a>

## Features

- Live MKR radio, with background playback and lock-screen controls on Android.
- Song title, artist and cover, loaded even before you press Play.
- 2 stream sources: MKR's own server and FastCast. If one fails, the app switches to the other and remembers it.
- Player page styles: MKR logo, song cover, audio wave (flat or circular, driven by the live audio), or synced lyrics from [LRCLIB](https://lrclib.net/).
- Floating player card with volume, mute and a level number.
- Light, dark, or follow the system theme.
- English, Bahasa Melayu, 中文 and தமிழ், or follow the phone's language.
- Sidebar that stays open on wide screens.

## Platforms

- [Android](https://github.com/saifymatteo/MKR-Unofficial-App-Flutter/releases/latest) (also on Google Play)
- [Windows](https://github.com/saifymatteo/MKR-Unofficial-App-Flutter/releases/latest)
- [Web](https://mkr.saifulmashuri.com/)
- iOS and macOS: the code builds, but there is no published release (see Problems).

## Dependencies

- [flutter_soloud](https://pub.dev/packages/flutter_soloud): plays the audio stream and gives the live spectrum for the audio wave.
- [audio_service](https://pub.dev/packages/audio_service): background playback, plus the notification and lock-screen controls.
- [audio_session](https://pub.dev/packages/audio_session): pauses on headphone unplug and calls, and lowers the volume for other apps.
- [http](https://pub.dev/packages/http): streams the audio and fetches song info and lyrics.
- [shared_preferences](https://pub.dev/packages/shared_preferences): saves the stream source, player style, volume and language.
- [adaptive_theme](https://pub.dev/packages/adaptive_theme): light, dark and system theme.
- [flutter_localizations](https://api.flutter.dev/flutter/flutter_localizations/flutter_localizations-library.html) and [intl](https://pub.dev/packages/intl): translations, with the ARB files in `lib/l10n/`.
- [google_fonts](https://pub.dev/packages/google_fonts): the app font.
- [font_awesome_flutter](https://pub.dev/packages/font_awesome_flutter): brand icons in the sidebar.
- [url_launcher](https://pub.dev/packages/url_launcher): opens the links in the sidebar.
- [desktop_window](https://pub.dev/packages/desktop_window): sets the minimum and maximum window size on desktop.

## TODO

- Add media controls on Windows (audio_service has no Windows support).
- Redesign the circular audio wave.

## Problems

- macOS: the app cannot be notarized for now.
- iOS: no IPA or App Store release, because of the cost.
- Lyrics: many local indie songs are not on LRCLIB, so they show "No lyrics for this song".
- Lyrics timing: the highlighted line is a guess, because the stream reaches you a few seconds after the server's clock.

## Technology

- Flutter: `3.47.9`, pinned in `mise.toml` (run `mise install`)
- Dart: `^3.13.0`
- Android SDK: `ANDROID_HOME` must point to an SDK with an NDK; flutter_soloud compiles C++ at build time.

## Compiles

Run `mise install` to get the pinned Flutter version, then `mise exec -- flutter run`.

Debug builds install beside the Play app on the same phone: they use the app ID `com.saifymatteo.mkr_flutter.debug` and the name "MKR Debug".

### Release

1. Bump `version:` in `pubspec.yaml` and commit.
2. Run `git tag -a v<version> -m "<changelog>"` and `git push --tags`.
3. [`.github/workflows/build.yml`](.github/workflows/build.yml) builds web, APK, AAB and Windows once. It attaches them to a **draft** GitHub Release and puts web on a Cloudflare preview URL (shown in the run summary). Nothing is public yet.
4. Test the APK and the preview URL.
5. Publish the draft release on GitHub. [`.github/workflows/deploy.yml`](.github/workflows/deploy.yml) then ships the same files, without a rebuild: web to Cloudflare Pages production, and the AAB to the Google Play production track.

To drop a bad build, delete the draft release and the tag.

Required repo secrets: `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`, `ANDROID_STORE_PASSWORD`, `CLOUDFLARE_API_TOKEN`, `CLOUDFLARE_ACCOUNT_ID`, `PLAY_SERVICE_ACCOUNT_JSON`. The web and Play steps skip with a warning when their secret is missing.

## Disclaimer

This project is my first Flutter project and my very first 'professional' project. Do hit me up if you have any feedback.
