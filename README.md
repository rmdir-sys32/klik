# Klik

**Your earbuds. Your shutter.**

Klik is an Android camera remote. It maps standard earbud media controls to a shutter action in the phone's camera app. The app uses Flutter for its interface and Kotlin for Android media-session and accessibility support.

## How to use

1. Pair your earbuds in Android Bluetooth settings.
2. Open Klik and enable **Klik camera control** in Accessibility settings.
3. Check Klik's Bluetooth audio status. If no audio device is detected, connect your earbuds in Android Bluetooth settings and tap refresh.
4. Tap **Open phone camera**, then use an earbud gesture that sends a standard media command.

Klik listens for common play, pause, next, previous, and other media-button commands. It briefly plays silent audio so Android routes those commands to Klik. Its accessibility service looks for a shutter control in the active camera app and clicks it when found.

The live preview is optional for using the phone camera button. It fills its preview frame without stretching the camera image. Klik checks Android's connected Bluetooth audio outputs; it does not scan nearby devices or identify every paired accessory.

## Compatibility

Event routing was verified with CMF Buds on Android phones. Camera shutter lookup includes common accessible shutter labels and a camera control ID observed on a Realme phone. Earbud makers can map gestures differently; Klik can only handle gestures that Android sends as standard media controls. Other phone models and camera apps still need testing.

## Build

No Android Studio is required. With Flutter and the Android SDK installed:

```powershell
flutter pub get
flutter analyze
flutter run
```

## Repository guide

- [`PROJECT.md`](PROJECT.md): product goals and constraints
- [`docs/DEVICE_TEST.md`](docs/DEVICE_TEST.md): device observations and compatibility notes
- [`scripts/watch-earbuds.ps1`](scripts/watch-earbuds.ps1): ADB media-command diagnostic
- [`lib/main.dart`](lib/main.dart): app interface
- [`android/app/src/main/kotlin/dev/klik/klik/MainActivity.kt`](android/app/src/main/kotlin/dev/klik/klik/MainActivity.kt): media-button and camera integration
- [`android/app/src/main/kotlin/dev/klik/klik/EarbudKeyService.kt`](android/app/src/main/kotlin/dev/klik/klik/EarbudKeyService.kt): camera shutter accessibility action

## GitHub release description

> Android camera remote that maps standard earbud media controls to the phone camera shutter, with Bluetooth connection status and a built-in camera preview. Flutter + Kotlin prototype.
