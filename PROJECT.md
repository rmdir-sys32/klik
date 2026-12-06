# Klik

Your earbuds. Your shutter.

## Product

A lean Android helper, built with Flutter and a small Kotlin bridge, that aims to
translate supported earbud media commands into shutter clicks in an existing camera
app. Initial test hardware: Google Pixel 6a and CMF Buds (exact variant unconfirmed).
Google Play is the intended distribution channel.

## First milestone: observe before remapping

1. Connect the Pixel through USB debugging and pair the buds normally.
2. Observe media-command routing while trying single, double, and long presses.
3. Repeat with music playing, music paused, and the Pixel Camera foregrounded.
4. Record which commands are visible and where they go. No events in logcat is
   inconclusive: production Android builds can omit Bluetooth/media logs.
5. Only after the command path is proven, add explicitly enabled shutter automation.

## Constraints

- Android only for this prototype. No Android Studio requirement.
- Flutter UI; Kotlin owns Android event handling and accessibility integration.
- No accounts, backend, ads, analytics, or direct Bluetooth scanning.
- No camera/microphone/storage permissions for a helper that does not capture media.
- Accessibility must be explained and enabled by the user. User consent alone does
  not guarantee Google Play approval; declarations and policy review remain required.
- Do not claim support for every earbud or camera app before hardware validation.
- Placeholder application ID: dev.klik.klik; choose a final owned ID before publishing.

## Next milestones

- Native event logging on the Pixel, then test event delivery outside Klik.
- Explicit user opt-in and camera-specific shutter action with an immediate off switch.
- Test photo, video start/stop, rotation, reconnects, and competing music sessions.
- Measure release download size, installed size, idle RAM, and battery impact.
- Prepare privacy policy, accessibility disclosure, Play declarations, and release signing.
