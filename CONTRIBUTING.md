# Contributing

Thanks for helping! Bug reports, fixes, new card layouts and documentation are
all welcome.

## Ground rule: no real card data

Never commit real card numbers, cardholder names or photos of real cards: not
in code, tests, fixtures, screenshots, issues or commit messages. Use the
public test numbers (4242 4242 4242 4242, 5555 5555 5555 4444,
3782 822463 10005, …), invented Luhn-valid numbers, or the example app's
sample cards.

## Setup

- Flutter **3.44.7** (pinned in [`.fvmrc`](.fvmrc); `fvm use` works).
- Xcode 27 for iOS, Android SDK 36 for Android.

```sh
git clone https://github.com/KarimEbrahemAbdelaziz/card_scanner_kit.git
cd card_scanner_kit
flutter pub get        # one pub workspace: resolves every package
```

On macOS, keep the clone out of iCloud-synced folders (Desktop, Documents):
iCloud breaks iOS code signing.

## Layout

| Path | What |
|---|---|
| `packages/card_scanner_kit` | The app-facing API: `CardScanner`, controller, widgets |
| `packages/card_scanner_kit_core` | Pure-Dart parsing (number layouts, expiry, name, brands, voting) |
| `packages/card_scanner_kit_platform_interface` | The native contract ([PROTOCOL.md](packages/card_scanner_kit_platform_interface/PROTOCOL.md)) and the fake platform |
| `packages/card_scanner_kit_ios` | Swift: AVFoundation and Vision |
| `packages/card_scanner_kit_android` | Kotlin: CameraX and ML Kit |
| `example` | The showcase app, integration tests and native XCTests |
| `website` | The documentation site (GitHub Pages) |
| `docs` | Architecture, acceptance checks, publishing |

Card logic lives once in `card_scanner_kit_core`; native code only runs the
camera and reports text. Read [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)
before larger changes.

## Checks

```sh
tool/check.sh                         # format, analyze, all Dart tests, iOS and Android builds
tool/check.sh --no-build              # the same without the builds
tool/check.sh --ios-tests             # also the native XCTests on an iPhone simulator
tool/check.sh --android-tests         # also the Kotlin unit tests
tool/check.sh --integration <device>  # also scan sample card photos on a device or emulator
```

- **Parser changes:** add a fixture to `packages/card_scanner_kit_core/test/fixtures`
  (see its README) that fails before your change.
- **UI changes:** golden tests live in `packages/card_scanner_kit/test` and
  `example/test`. Update them on purpose with
  `flutter test --update-goldens <file>`, on macOS: goldens are compared
  only on macOS (CI's macOS job), and other systems just render them.
- **Protocol changes:** update Dart, Swift, Kotlin and `PROTOCOL.md` together.

## Commits and pull requests

- [Conventional Commits](https://www.conventionalcommits.org/) with a scope:
  `feat(core): …`, `fix(android): …`, `docs: …`.
- One topic per pull request, with tests, and a CHANGELOG entry in each
  package you changed.
- Fill in the pull request checklist.

## Code of conduct

This project follows the [Code of Conduct](CODE_OF_CONDUCT.md).
