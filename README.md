# MyKampus Radio Unofficial Apps

![Demo](https://github.com/saifymatteo/mkr_flutter/blob/master/images/github/MKR_Unofficial_App_Demo.gif)

A clone app of [MyKampus Radio apps](https://play.google.com/store/apps/details?id=info.mykampusradio.station) with the main purpose is to be on multiple platform.

<a href='https://play.google.com/store/apps/details?id=com.saifymatteo.mkr_flutter&pcampaignid=pcampaignidMKT-Other-global-all-co-prtnr-py-PartBadge-Mar2515-1'><img alt='Get it on Google Play' src='https://play.google.com/intl/en_us/badges/static/images/badges/en_badge_web_generic.png' width=300 /></a>

## Platforms

- [Android](https://github.com/saifymatteo/MKR-Unofficial-App-Flutter/releases/latest)
- iOS
- [Windows](https://github.com/saifymatteo/MKR-Unofficial-App-Flutter/releases/latest)
- MacOS
- [Web](https://mkr.saifulmashuri.com/)

## Dependecies

- [font_awesome_flutter](https://pub.dev/packages/font_awesome_flutter): used for alternative Material icons.
- [google_fonts](https://pub.dev/packages/google_fonts): used for to set the apps font.
- [just_audio](https://pub.dev/packages/just_audio): used to manage audio streaming.
- [just_audio_libwinmedia](https://pub.dev/packages/just_audio_libwinmedia): required for Windows platform for ```just_audio```.
- [audio_service](https://pub.dev/packages/audio_service): used with ```just_audio``` to add background playback and as well notification on Android.
- [http](https://pub.dev/packages/http): used to get metadata.
- [loading_animation_widget](https://pub.dev/packages/loading_animation_widget): used to show animated loading while the Audio player is loading.
- [url_launcher](https://pub.dev/packages/url_launcher): used to launch url in ```Drawer``` of the app.
- [adaptive_theme](https://pub.dev/packages/adaptive_theme): used for light and dark mode for the app.
- [desktop_window](https://pub.dev/packages/desktop_window): used to set Windows minimum and maximum screen size.

## TODO

- Add audio notification (Windows).
- Audio stream broken suddenly. Possible [fix](https://github.com/ryanheise/just_audio/issues/4#issuecomment-643762611).

## Problem

- MacOS: unable to notarize the app for now.
- iOS: unable to create IPA or publish to App Store due to cost

## Technology

- Flutter: `3.47.9`, pinned in `mise.toml` (run `mise install`)
- Dart: `^3.13.0`

## Compiles

Run `mise install` to get the pinned Flutter version, then `mise exec -- flutter run`.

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
