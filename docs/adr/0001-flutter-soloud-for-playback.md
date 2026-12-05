# Play the radio with flutter_soloud, not just_audio

The audio wave must move with the live music, and that needs the audio's frequency data (FFT). just_audio cannot give FFT data on every platform, so the app plays through flutter_soloud. The app fetches the stream over HTTP itself and feeds it to soloud, as soloud's own web radio example does. audio_service still drives the notification and lock screen, and audio_session handles headphone unplug and calls.

## Consequences

- Pause closes the connection; Play reconnects at the live point. The old player kept buffering while paused.
- soloud compiles C++ at build time, so Android builds need the NDK.
- The web page must load soloud's script before Flutter starts (`web/index.html`).
