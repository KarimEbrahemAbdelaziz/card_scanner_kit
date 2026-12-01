# Acceptance checks

What was checked before tagging `v0.1.0`, and what still needs a person with
a phone. Rerun the automated checks before any later tag.

## Automated

Run on 2026-12-01 on the code tagged `v0.1.0`; only version numbers and
docs changed after the run (Flutter 3.44.7, Xcode 27.1, iPhone 17 simulator
on iOS 27.2, Android emulator on API 36).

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

### iPhone

- [x] Live scan of a single-row card (milestone 3)
- [x] Live scan of a boxed single-column Mada card (milestone 3)
- [ ] With the 0.1.0 example: **Scan a card** reads both layouts and shows
      the result
- [ ] **Custom scanner** and **Debug scanner** read a card
- [ ] Deny camera access, allow it in Settings, return: scanning starts
- [ ] Torch on and off; the vertical-card frame
- [ ] Send the app to the background mid-scan and back: scanning resumes
- [ ] A 15 s time limit (Settings) closes the scanner with a failure
- [ ] **Scan a photo** with a photo of a card

### Android phone

- [ ] The same list as the iPhone, on Android 7 or newer
- [ ] A phone with a large main sensor: the close-focus zoom keeps a card held
      close in focus
- [ ] "Don't ask again" on the permission prompt, then Settings
- [ ] A release build (`flutter build apk --release`) reads a card
