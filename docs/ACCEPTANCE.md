# Acceptance checks

What was checked before release, and the checklist to repeat on phones.
Rerun the automated checks before every tag.

## Automated

Last run on 2026-12-01 for `v1.0.0`, after the rename to `card_scanner_kit`
(Flutter 3.44.7, Xcode 27.1, iPhone 17 simulator on iOS 27.2, Android
emulator on API 36).

| Check | Command | Result |
|---|---|---|
| Toolchain, iOS 15.1 target everywhere, format, analyze with `--fatal-infos` | `tool/check.sh` | Passed |
| Dart tests: core 104, platform interface 46, plugin 104 (with 7 goldens), example 48 (with 12 goldens) | `tool/check.sh` | 302 passed |
| Example builds: iOS (debug, no codesign) and Android (debug APK) | `tool/check.sh` | Passed |
| Native iOS tests: wire types, coordinates, permissions, interruptions, channel replies, Vision on generated cards | `tool/check.sh --ios-tests` | 19 passed |
| Android unit tests: wire types, coordinate math, permissions, EXIF, frame-rate limit, camera errors, close-focus zoom | `tool/check.sh --android-tests` | 25 passed |
| Photo scans through ML Kit: four generated cards, four sample cards, no card, invalid bytes | `tool/check.sh --integration emulator-5554` | 10 passed |
| Photo scans through Vision: the same ten cases | `flutter test integration_test/photo_scan_test.dart -d <simulator>` | 10 passed |
| Live camera session on the emulator: upright frames, 10 fps cap, pause, resume, stop | `integration_test/camera_session_test.dart` (grant camera access first) | Passed |

## Release builds

| Check | Result |
|---|---|
| Android release APK (R8 full mode) on the emulator: a sample card read from a photo, and the live camera at about 8 fps | Passed, after adding the consumer R8 rules; without them ML Kit failed with `NoSuchMethodException` |
| iOS release build installed on an iPhone | Passed |
| Preview orientation on Android with Impeller (`ImageReader`) and with Impeller off (`SurfaceTexture`) | Upright, not stretched |

## On a phone (manual)

The emulator's camera shows a virtual room, and simulators have no camera, so
live card reading needs a phone. Never record or commit real card numbers.

| Phone | Result |
|---|---|
| iPhone (iOS 27) | Live scans of a single-row card and a boxed single-column Mada card (milestone 3); the 0.1.0 example app |
| Android phone | Tested by the maintainer with the 0.1.0 example app: working |

Repeat this list before each release, on both platforms:

- [ ] **Scan a card** reads a single-row and a single-column card and shows the result
- [ ] **Custom scanner** and **Debug scanner** read a card
- [ ] Deny camera access, allow it in Settings, return: scanning starts
- [ ] Android: "Don't ask again", then Settings
- [ ] Torch on and off; the vertical-card frame
- [ ] Send the app to the background mid-scan and back: scanning resumes
- [ ] A 15 s time limit (Settings) closes the scanner with a failure
- [ ] **Scan a photo** with a photo of a card
- [ ] A release build reads a card (`flutter build apk --release`, or an
      iOS release build)
