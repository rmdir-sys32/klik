# Changelog

## 0.1.6 — 2026-12-13

- Show whether Android reports a Bluetooth audio output connected.
- Refresh connection status automatically when audio devices change, and add a manual refresh action.
- Add a shortcut to Android Bluetooth settings when no device is detected.
- Use the phone's default camera app and fill the preview frame without distorting the image.
- Keep shutter actions limited to standard media-button events and accessible camera shutter controls.

This is a prerelease build. Device, earbud, and camera-app compatibility still needs broader testing. The connection indicator reflects Bluetooth audio outputs reported by Android; it does not scan or enumerate nearby Bluetooth devices.
