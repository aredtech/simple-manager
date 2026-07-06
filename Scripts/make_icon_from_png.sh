#!/usr/bin/env bash
# Generate AppIcon.icns from a single 1024+px PNG source.
# Usage: ./make_icon_from_png.sh <source.png> <output.icns>
set -euo pipefail

SRC="${1:?usage: make_icon_from_png.sh <source.png> <output.icns>}"
OUT="${2:?usage: make_icon_from_png.sh <source.png> <output.icns>}"

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

ICONSET="$WORK_DIR/icon.iconset"
mkdir -p "$ICONSET"

# Required sizes: name, px
SIZES=(
  "icon_16x16 16"
  "icon_16x16@2x 32"
  "icon_32x32 32"
  "icon_32x32@2x 64"
  "icon_128x128 128"
  "icon_128x128@2x 256"
  "icon_256x256 256"
  "icon_256x256@2x 512"
  "icon_512x512 512"
  "icon_512x512@2x 1024"
)

for entry in "${SIZES[@]}"; do
  name="${entry%% *}"
  px="${entry##* }"
  sips -s format png -z "$px" "$px" "$SRC" --out "$ICONSET/$name.png" >/dev/null
done

mkdir -p "$(dirname "$OUT")"
iconutil -c icns "$ICONSET" -o "$OUT"
echo "==> Wrote $OUT"