# Security policy

Card Scanner Kit handles payment card data on the device, so security and
privacy reports are taken seriously.

## Reporting a vulnerability

Please **don't open a public issue**. Report privately through GitHub:
[Report a vulnerability](https://github.com/KarimEbrahemAbdelaziz/card_scanner_kit/security/advisories/new).

Include what you found, how to reproduce it, and the affected versions and
platforms. Don't include real card data. You'll get a reply within a week,
and a fix or a plan as soon as the issue is confirmed.

## In scope

- Card data leaving the device, being written to disk, or appearing in logs.
- Camera frames or recognized text reaching places they shouldn't.
- Anything that defeats `secureScreen` on Android.

## Supported versions

Fixes go into the latest release.

| Version | Supported |
|---|---|
| 1.x | Yes |
