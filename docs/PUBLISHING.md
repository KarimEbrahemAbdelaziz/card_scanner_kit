# Publishing

How to put the repository on GitHub and the packages on pub.dev. Everything
in the repository is already prepared; these are the steps that need your
accounts.

## 1. GitHub

1. Create the repository `KarimEbrahemAbdelaziz/card_scanner_kit` (public,
   without a README, license or .gitignore, since they exist here).
2. Push:

   ```sh
   git remote add origin https://github.com/KarimEbrahemAbdelaziz/card_scanner_kit.git
   git push -u origin main
   git push origin v1.0.0
   ```

3. **Pages:** Settings → Pages → Source: **GitHub Actions**. The
   [Docs site](../.github/workflows/pages.yml) workflow then publishes the
   website and the API reference to
   <https://karimebrahemabdelaziz.github.io/card_scanner_kit/> on every push to
   `main` that touches them (or run it by hand from the Actions tab).
4. **Security:** Settings → Security → enable **Private vulnerability
   reporting** (the [security policy](../SECURITY.md) links to it).
5. **About:** add the website URL and topics such as `flutter`,
   `flutter-plugin`, `card-scanner`, `ocr`, `credit-card`, `mada`.
6. Optional: protect `main` and require the **CI** checks.

The example app's Xcode project contains your Apple team ID
(`DEVELOPMENT_TEAM` in `example/ios/Runner.xcodeproj/project.pbxproj`). It
isn't secret, but if you'd rather not publish it, clear it and let each
contributor pick a team in Xcode.

## 2. pub.dev

### Before the first upload

- `dart pub login` with the Google account that should own the packages.
- Optional but recommended: create a
  [verified publisher](https://dart.dev/tools/pub/verified-publishers) for a
  domain you own, and transfer the packages to it after uploading.
- Run every check and a dry run of each package from a clean `main`:

  ```sh
  tool/check.sh --ios-tests --android-tests
  for p in core platform_interface ios android; do
    (cd packages/card_scanner_kit_$p && flutter pub publish --dry-run)
  done
  (cd packages/card_scanner_kit && flutter pub publish --dry-run)
  ```

  Each dry run should report no warnings.

### Upload order

The packages depend on each other by version, and pub.dev only accepts a
package whose dependencies are already published. Publish in this order:

```sh
(cd packages/card_scanner_kit_core && flutter pub publish)
(cd packages/card_scanner_kit_platform_interface && flutter pub publish)
(cd packages/card_scanner_kit_ios && flutter pub publish)
(cd packages/card_scanner_kit_android && flutter pub publish)
(cd packages/card_scanner_kit && flutter pub publish)
```

Publishing can't be undone: a version can be retracted within 7 days, but
never deleted or reused.

### After the first upload

- The pub.dev badge in the README starts working.
- The "Before the packages are on pub.dev" sections in the README and on the
  website can be removed.

## 3. Later releases

1. Update the code and each changed package's CHANGELOG.
2. Bump versions following [semantic versioning](https://semver.org/). Bump
   a dependency constraint (for example `card_scanner_kit_core: ^1.1.0`) when a
   package needs a newer sibling.
3. Run the checks in section 2, publish the changed packages in the same
   order, then tag the release (`git tag -a v1.1.0`) and push the tag.

A change to the platform channel contract ([PROTOCOL.md](../packages/card_scanner_kit_platform_interface/PROTOCOL.md))
needs new releases of the platform interface and both implementations
together.
