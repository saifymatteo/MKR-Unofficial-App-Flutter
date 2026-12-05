# Lyrics come from LRCLIB and show as a full list with a soft highlight

The app looks up lyrics on LRCLIB by title, artist and length; it needs no API key or proxy. The radio reaches each listener a few seconds after the server clock, by an amount the app cannot know (it guesses 3 s). So the app shows the full lyrics as a scrollable list and only highlights the line it thinks is sung, with auto-scroll that pauses when the user scrolls. A karaoke-style view of one line at a time was tried and dropped, because a wrong delay made it look broken.

## Consequences

Many local indie songs are not on LRCLIB; "No lyrics" is an accepted result.
