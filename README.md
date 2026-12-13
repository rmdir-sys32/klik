# Klik

**Your earbuds. Your shutter.**

Klik is an Android prototype that turns wireless earbud media-button presses into a camera shutter action. It uses Flutter for the small app interface and Kotlin for Android media-session and accessibility integration.

> **Current status:** The media-button route and shutter click were verified with CMF Buds on a Pixel 6a. Realme Camera shutter discovery was added for the RMX3430. Klik is an Android prototype; support depends on the earbud sending standard media controls and the camera exposing an accessible shutter control.

## Try it on the tested phone

1. Install and open Klik on your Android phone.
2. Enable **Klik earbud test** in Android Accessibility settings.
3. In Klik, tap **Open phone camera**. Android opens the device's camera app.
4. Use an earbud gesture that sends a media-button command to take a photo.

Klik briefly plays silent audio so Android routes earbud media-button commands to its media session. Standard play, pause, next, previous, stop, and related media commands are mapped to the shutter. The accessibility service looks for a shutter control in the active camera app and clicks it when found. Earbud gestures vary by model, and only gestures that send standard media commands can be handled.

## Requirements

- Android phone; event routing tested on Pixel 6a and Realme RMX3430
- Wireless earbuds that send standard Android media commands; tested with CMF Buds
- Flutter SDK and Android SDK to build from source

No Android Studio is required. On the original development machine, Flutter is at `E:\tools\flutter` and the standalone Android SDK is at `E:\tools\android-sdk`.

```powershell
$env:Path = 'E:\tools\flutter\bin;' + $env:Path
cd E:\CODE\klik
flutter pub get
flutter analyze
flutter run
```

## Earbud command diagnostic

To inspect media commands over USB debugging without opening the app:

```powershell
adb devices
.\scripts\watch-earbuds.ps1
```

Try one press at a time. Press Ctrl+C to stop. Add `-Snapshot` to inspect the active media session, or `-Raw` to show more diagnostic logs. Log output varies by phone; no output does not prove that an earbud sent no command. See [the device test notes](docs/DEVICE_TEST.md).

## Current limitations

- Start from Klik and tap **Open phone camera** to route earbud commands to Klik.
- Only photo capture was confirmed; video controls are not implemented.
- Camera shutter discovery uses accessible shutter labels and a Realme Camera shutter resource ID.
- Compatibility with other phones, earbud models, camera apps, and Android versions is not universal or fully verified. Earbuds must send a standard Android media-button command for their gesture.
- Accessibility access must be enabled by the user. The service reads the active window to locate the shutter control.
- This prototype has not been prepared or reviewed for Google Play release.

## Repository guide

- [`PROJECT.md`](PROJECT.md): product goals and constraints
- [`docs/DEVICE_TEST.md`](docs/DEVICE_TEST.md): test setup, observations, and known limits
- [`scripts/watch-earbuds.ps1`](scripts/watch-earbuds.ps1): ADB diagnostic script
- [`lib/main.dart`](lib/main.dart): Flutter interface
- [`android/app/src/main/kotlin/dev/klik/klik/MainActivity.kt`](android/app/src/main/kotlin/dev/klik/klik/MainActivity.kt): media session and camera launch
- [`android/app/src/main/kotlin/dev/klik/klik/EarbudKeyService.kt`](android/app/src/main/kotlin/dev/klik/klik/EarbudKeyService.kt): accessibility shutter action

## GitHub repository description

> Android camera remote that maps wireless earbud media controls to the phone camera shutter. Flutter + Kotlin prototype.

## Logo

![Klik logo](assets/klik-logo.png)

