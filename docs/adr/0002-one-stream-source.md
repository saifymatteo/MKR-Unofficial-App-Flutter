# One stream source drives audio, song info and Settings

Audio, song info and the Settings value always follow the same stream source. When the user's pick does not play, the app plays the other source and saves it as the new pick, so a dead pick never stays selected. A new install checks the sources in the background and saves the first one that works. We tried a separate "pick" and "playing source", and song info from the pick only; both left the screen showing a source that was not playing.

## Consequences

- The saved pick is the string `in-house` for the MKR stream. Keep that value: changing it resets every user's saved pick.
- The fallback toast shows at most once per session.
