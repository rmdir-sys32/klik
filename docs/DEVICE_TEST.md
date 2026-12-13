# Pixel 6a + CMF Buds: first observation

Date: 2026-12-07 (user timezone: Asia/Calcutta).

## Setup

- Phone identified through ADB: Pixel 6a, Android 17.
- Earbuds reported by user: CMF Buds; exact variant not yet confirmed.
- Method: filtered ADB logcat, without installing an app or changing permissions.

## Observed commands

The phone logged these media key names from the Bluetooth package:

```text
KEYCODE_MEDIA_PLAY  ACTION_DOWN / ACTION_UP
KEYCODE_MEDIA_PAUSE ACTION_DOWN / ACTION_UP
KEYCODE_MEDIA_NEXT  ACTION_DOWN / ACTION_UP
```

The destination was `com.brave.browser/Brave`, the current media-button session.
The user confirmed: double-tapping the buds paused a YouTube video.
Repeated live capture reproduced `KEYCODE_MEDIA_PAUSE` and a transition to
`PAUSED` after the user reported missing terminal output. `KEYCODE_MEDIA_PREVIOUS`
was also seen. The pasted excerpt contained playback-state updates only; it did
not contain a media-button event. No transport or filter failure was established.
Do not assign the NEXT or PLAY commands to particular gestures without another
controlled test; several presses happened during this observation window.

## What this proves

The buds produce media commands that reach the phone. This is not a raw report of
every touch on the buds: firmware interprets gestures before sending commands.

## Not yet proven

- Delivery of the same commands to a third-party app or AccessibilityService.
- Reliable interception while Pixel Camera is open, or while music is playing.
- Shutter clicks, video control, or compatibility with other earbuds.

## Accessibility diagnostic, 2026-12-07

Installed a debug Klik build with an `AccessibilityService` requesting key-event
filtering. The user enabled the service; ADB confirmed it was enabled. With the
built-in Pixel Camera foregrounded, the user double-tapped a CMF Bud. No
`KlikEvents` key event appeared in logcat. Android reported no media-button
session at that time. An active paused `MediaSession` in Klik, and a temporary
`PLAYING` state, did not become the selected media-button target either.

This does not prove that no Android device or earbud can work. It does show that
the tested gesture did not reach Klik through Activity key handling, a simple
media session, or accessibility key filtering in this configuration. The
accessibility key filter test was diagnostic and was disabled after testing.

## Audio routing experiment

Klik briefly played a one-second silent PCM stream and kept its media session
active while opening Pixel Camera. Android then selected `dev.klik.klik/Klik
camera` as the media-button session even after the stream stopped. A CMF Bud
double tap produced `KEYCODE_MEDIA_PAUSE` and `KEYCODE_MEDIA_PLAY` in Klik's
media-session callback. This proves the button route on the tested phone.

The next build linked these commands to Pixel Camera's accessible `Take photo`
control. With Klik's accessibility service enabled and Pixel Camera open, the
user double-tapped a CMF Bud and confirmed that Pixel Camera took a photo.
`KlikEvents` logged a media command followed by `Shutter click: true`.

This proves photo capture on the tested Pixel 6a and CMF Buds. It does not yet
prove video start/stop, support for other camera apps or earbuds, reliable
operation after Android kills Klik, or a setup-free path that lets the user open
Camera directly every time. The current test flow opens Klik first and taps
`Test earbuds in Pixel Camera` to claim media-button routing.

Bluetooth-originated media commands can take a different route from physical
keyboard keys; a working ADB trace does not guarantee accessibility key filtering
will receive them. Test this before committing to a remapping architecture.

## Follow-up: handle every media-button command

On 2026-12-13, live logs showed the enabled Klik session receiving
`KEYCODE_MEDIA_NEXT` and `KEYCODE_MEDIA_PLAY`. PLAY clicked the shutter, but NEXT
was only logged because the prototype initially mapped only play/pause commands.
The implementation now maps every standard media-button key code, including
next/previous, to the shutter. This allows different earbud gesture mappings to
work when they emit standard media commands. It still cannot receive proprietary
touch events or guarantee support across all earbud models and Android builds.

On the connected Realme RMX3430, the camera accessibility tree identifies the
built-in shutter as `com.oplus.camera:id/shutter_button` with label `"Shutter"
button`. Klik now searches recognized camera windows for a clickable shutter
label or that shutter resource ID, rather than requiring Pixel Camera's package.

## Repeat

Run `scripts/watch-earbuds.ps1`, try exactly one gesture at a time, and note both
the key name and the target session. Use `-Snapshot` for the media-session state.
No raw log dump is committed because device logs can contain unrelated app data.
