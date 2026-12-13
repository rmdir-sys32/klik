# Klik

**Your earbuds. Your shutter.**

Klik is an Android prototype that turns wireless earbud media-button presses into a camera shutter action. It uses Flutter for the small app interface and Kotlin for Android media-session and accessibility integration.

> **Current status:** A CMF Bud double tap successfully took a photo in the built-in Pixel Camera on a Google Pixel 6a. This is a tested prototype, not a universal earbud solution or a Play Store release.

## Try it on the tested phone

1. Install and open Klik on the Pixel 6a.
2. Enable **Klik earbud test** in Android Accessibility settings.
3. In Klik, tap **Test earbuds in Pixel Camera**.
4. When Pixel Camera opens, use an earbud gesture that sends a media-button command to take a photo.

Klik briefly plays silent audio so Android routes earbud media-button commands to its media session. Play, pause, next, previous, stop, and other standard media-button commands are all mapped to the shutter, so the earbud brand's specific gesture mapping does not have to be configured in Klik. Its accessibility service then finds and clicks Pixel Camera's accessible **Take photo** control.

## Requirements

- Android phone; tested on Google Pixel 6a
- Wireless earbuds that send Android media commands; tested with CMF Buds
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

- Start the test from Klik before opening Pixel Camera.
- Only photo capture was confirmed; video controls are not implemented.
- Camera shutter discovery currently targets Pixel Camera's accessibility label and package.
- Compatibility with other phones, earbud models, camera apps, and Android versions is unverified. Earbuds must send a standard Android media-button command for their gesture.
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

> Android app that maps wireless earbud media-button presses to the camera shutter. Flutter + Kotlin prototype, tested with CMF Buds on Pixel 6a.

## Logo

![Klik logo](assets/klik-logo.png)

