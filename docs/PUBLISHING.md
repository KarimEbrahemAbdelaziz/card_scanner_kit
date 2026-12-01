# Releasing

The repository lives at
<https://github.com/KarimEbrahemAbdelaziz/card_scanner_kit>, the packages on
[pub.dev](https://pub.dev/packages/card_scanner_kit), and the documentation at
<https://karimebrahemabdelaziz.github.io/card_scanner_kit/>.

## How a release flows

1. **CI** ([ci.yml](../.github/workflows/ci.yml)) checks every push to `main`
   and every pull request: format, analysis and all Dart tests on Ubuntu, the
   Android build with the Kotlin tests on Ubuntu, and the golden comparisons
   and the iOS build on macOS. GitHub's macOS runners are sometimes
   short of capacity; when a macOS job is cancelled with "not acquired by
   Runner", re-run it.
2. **A version tag** (`v1.0.0`, `v1.1.0`, …) deploys the documentation site
   and API reference to GitHub Pages
   ([pages.yml](../.github/workflows/pages.yml)). The `github-pages`
   environment allows deployments from `v*` tags. To redeploy without a new
   tag, run **Docs site** from the Actions tab.
3. **pub.dev** gets each changed package, published from the tagged commit.

## Releasing a new version

1. Make the changes and add an entry to the CHANGELOG of each changed
   package.
2. Bump the versions following [semantic versioning](https://semver.org/).
   Raise a sibling constraint (for example `card_scanner_kit_core: ^1.1.0`)
   when a package needs the newer sibling.
3. Check everything, including a dry run of each package to publish:

   ```sh
   tool/check.sh --ios-tests --android-tests
   (cd packages/card_scanner_kit_core && flutter pub publish --dry-run)
   ```

4. Commit, tag and push. The tag deploys the website:

   ```sh
   git tag -a v1.1.0 -m "card_scanner_kit 1.1.0"
   git push origin main v1.1.0
   ```

5. Publish the changed packages, dependencies first:

   ```sh
   (cd packages/card_scanner_kit_core && flutter pub publish)
   (cd packages/card_scanner_kit_platform_interface && flutter pub publish)
   (cd packages/card_scanner_kit_ios && flutter pub publish)
   (cd packages/card_scanner_kit_android && flutter pub publish)
   (cd packages/card_scanner_kit && flutter pub publish)
   ```

   pub.dev only accepts a package whose dependencies are already published,
   so keep this order. A published version can be retracted within 7 days,
   but never deleted or reused.

A change to the platform channel contract
([PROTOCOL.md](../packages/card_scanner_kit_platform_interface/PROTOCOL.md))
needs new releases of the platform interface and both implementations
together.

## Repository settings

- **Pages:** source **GitHub Actions**; the `github-pages` environment allows
  the default branch and `v*` tags.
- **Security:** enable **Private vulnerability reporting** (Settings →
  Security), which the [security policy](../SECURITY.md) links to.
- **Optional:** a [verified publisher](https://dart.dev/tools/pub/verified-publishers)
  on pub.dev, and branch protection on `main` requiring the CI checks.

The example app's Xcode project contains the maintainer's Apple team ID
(`DEVELOPMENT_TEAM` in `example/ios/Runner.xcodeproj/project.pbxproj`).
Contributors pick their own team in Xcode when they run the example on a
device.
