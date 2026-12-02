#!/usr/bin/env bash
# Renders the website's feature panels (website/assets/showcase/*.webp) and
# social card (website/assets/og-image.jpg) from showcase.html.
#
# Needs Google Chrome and cwebp (brew install webp). Set CHROME to use
# another Chrome or Chromium binary.
set -euo pipefail

cd "$(dirname "$0")"
here=$(pwd)
root=$(cd ../.. && pwd)
out="$root/website/assets/showcase"
chrome="${CHROME:-/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

shoot() { # id, width, height, scale
  "$chrome" --headless=new --disable-gpu --hide-scrollbars \
    --allow-file-access-from-files --force-device-scale-factor="$4" \
    --window-size="$2,$3" --screenshot="$tmp/$1.png" \
    "file://$here/showcase.html?panel=$1" >/dev/null 2>&1
}

mkdir -p "$out"
for id in scan layouts accuracy networks privacy custom photos theming; do
  shoot "$id" 540 675 2
  cwebp -quiet -q 88 "$tmp/$id.png" -o "$out/$id.webp"
  echo "website/assets/showcase/$id.webp"
done

shoot og 1200 630 1
sips -s format jpeg -s formatOptions 90 "$tmp/og.png" \
  --out "$root/website/assets/og-image.jpg" >/dev/null
echo "website/assets/og-image.jpg"
