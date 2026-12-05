# MKR Unofficial

A fan-made player for MyKampus Radio, a Malaysian campus radio station. It plays the live broadcast and shows what is on air.

## Station and streams

**MKR**:
MyKampus Radio, the station itself.
_Avoid_: using "MKR" alone for the stream

**Stream source**:
One place the app can play the live broadcast from, with its own song info. The app has two: the MKR stream and the FastCast stream.
_Avoid_: channel, server, source URL

**MKR stream**:
The stream source on MKR's own server. It is the default, and it can be offline.
_Avoid_: in-house stream, MKR (alone)

**FastCast stream**:
The stream source on MKR's old FastCast host. It is the fallback while MKR moves to its own server.
_Avoid_: Fastcast, old stream

**Fallback**:
The switch to the other stream source when the chosen one does not play. The fallback also becomes the user's saved pick.
_Avoid_: failover (in prose), retry

**Song info**:
The title, artist, album and cover of the song on air, from the current stream source.
_Avoid_: metadata (in prose), now playing, track info

## Player

**Player page**:
The main page. It shows one player display and the player card.
_Avoid_: home, Listen Now page

**Player card**:
The floating card at the bottom of every page, with the cover, title, artist, play/pause and volume.
_Avoid_: banner, mini player

**Player display**:
What the player page shows: the MKR logo, the song cover, a flat audio wave, a circular audio wave, or lyrics. The user picks one in Settings.
_Avoid_: player mode, view

**Audio wave**:
A display that moves with the live audio. It is flat when nothing plays.
_Avoid_: visualiser, equaliser, spectrum

**Lyrics**:
The words of the song on air, as a scrollable list. In synced lyrics, the app highlights the line it thinks is sung.
_Avoid_: karaoke

## App

**Sidebar**:
The navigation panel. On wide windows it stays open beside the page; on narrow ones it opens over the page.
_Avoid_: drawer (in prose), menu

**Toast**:
A short message at the top centre of the page, such as a fallback notice.
_Avoid_: snackbar, notification
