#!/usr/bin/env bash
# Runs every quality gate for the workspace: toolchain, dependencies, iOS
# deployment target, formatting, analysis, tests and native builds.
#
# Usage: tool/check.sh [--no-build]
#   --no-build   skip the iOS and Android example builds (fast inner loop)
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

IOS_TARGET="15.1"
BUILD=1

for arg in "$@"; do
  case "$arg" in
    --no-build) BUILD=0 ;;
    -h | --help)
      sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      echo "Unknown option: $arg (see --help)" >&2
      exit 2
      ;;
  esac
done

if [[ -t 1 ]]; then
  BLUE=$'\033[1;34m' GREEN=$'\033[32m' BOLD_GREEN=$'\033[1;32m' RED=$'\033[1;31m' RESET=$'\033[0m'
else
  BLUE='' GREEN='' BOLD_GREEN='' RED='' RESET=''
fi
step() { printf '\n%s==> %s%s\n' "$BLUE" "$*" "$RESET"; }
ok() { printf '    %s✓%s %s\n' "$GREEN" "$RESET" "$*"; }
note() { printf '    - %s\n' "$*"; }
fail() {
  printf '\n%s✗ %s%s\n' "$RED" "$*" "$RESET" >&2
  exit 1
}

# ---------------------------------------------------------------------------
step "Toolchain"
expected_flutter="$(sed -nE 's/.*"flutter"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/p' .fvmrc)"
actual_flutter="$(flutter --version --machine 2>/dev/null |
  sed -nE 's/.*"frameworkVersion"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/p')"
[[ "$actual_flutter" == "$expected_flutter" ]] ||
  fail "Flutter $expected_flutter expected (pinned in .fvmrc), found ${actual_flutter:-none}"
ok "Flutter $actual_flutter, $(dart --version 2>&1 | sed -E 's/ \(.*//')"

# ---------------------------------------------------------------------------
step "Dependencies"
flutter pub get >/dev/null
ok "workspace resolved"

# ---------------------------------------------------------------------------
step "iOS deployment target ($IOS_TARGET everywhere)"
expect_line() { # <file> <fixed string that must appear>
  grep -qF -- "$2" "$1" || fail "$1 must contain: $2"
  ok "$1"
}
expect_line packages/card_scanner_plus_ios/ios/card_scanner_plus_ios.podspec \
  "s.platform         = :ios, '$IOS_TARGET'"
expect_line packages/card_scanner_plus_ios/ios/card_scanner_plus_ios/Package.swift \
  ".iOS(\"$IOS_TARGET\")"
expect_line example/ios/Podfile "IOS_DEPLOYMENT_TARGET = '$IOS_TARGET'"
pbxproj=example/ios/Runner.xcodeproj/project.pbxproj
if grep -E 'IPHONEOS_DEPLOYMENT_TARGET = ' "$pbxproj" | grep -vqF "= $IOS_TARGET;"; then
  fail "$pbxproj has an IPHONEOS_DEPLOYMENT_TARGET other than $IOS_TARGET"
fi
ok "$pbxproj"

# ---------------------------------------------------------------------------
step "Format"
dart format --output=none --set-exit-if-changed packages example >/dev/null ||
  fail "unformatted files; run: dart format packages example"
ok "all Dart files formatted"

# ---------------------------------------------------------------------------
step "Analyze"
dart analyze --fatal-infos
ok "no analyzer issues"

# ---------------------------------------------------------------------------
step "Tests"
# The compact reporter redraws one line on a terminal but floods logs.
if [[ -t 1 ]]; then reporter=compact; else reporter=failures-only; fi
for pkg in packages/* example; do
  if [[ ! -d "$pkg/test" ]]; then
    note "$pkg: no tests yet"
    continue
  fi
  if grep -qE '^[[:space:]]+sdk:[[:space:]]+flutter' "$pkg/pubspec.yaml"; then
    (cd "$pkg" && flutter test --no-pub --reporter="$reporter")
  else
    (cd "$pkg" && dart test --reporter="$reporter")
  fi
  ok "$pkg"
done

# ---------------------------------------------------------------------------
if [[ "$BUILD" == 1 ]]; then
  if [[ "$(uname -s)" == "Darwin" ]]; then
    step "Build example for iOS (debug, no codesign)"
    # iCloud Drive adds extended attributes to files while Xcode signs them,
    # which fails with "resource fork, Finder information, or similar detritus".
    icloud="$HOME/Library/Mobile Documents/com~apple~CloudDocs"
    for synced in Desktop Documents; do
      if [[ "$ROOT" == "$HOME/$synced"/* && -e "$icloud/$synced" ]]; then
        note "warning: the repo is inside iCloud-synced ~/$synced; iOS codesigning may fail."
        note "         Move it to a folder iCloud doesn't sync (e.g. ~/Development) if it does."
      fi
    done
    (cd example && flutter build ios --debug --no-codesign)
    ok "iOS build"
  else
    step "Build example for iOS"
    note "skipped: requires macOS"
  fi

  step "Build example for Android (debug APK)"
  (cd example && flutter build apk --debug)
  ok "Android build"
else
  step "Native builds"
  note "skipped (--no-build)"
fi

printf '\n%sAll checks passed.%s\n' "$BOLD_GREEN" "$RESET"
