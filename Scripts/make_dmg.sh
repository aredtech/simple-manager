#!/usr/bin/env bash
# Build a DMG with a drag-to-Applications layout for SimpleManager.
# Usage: ./Scripts/make_dmg.sh <path-to-app-bundle> <output.dmg> [volume-name]
set -euo pipefail

APP_BUNDLE="${1:?usage: make_dmg.sh <app-bundle> <output.dmg> [volume-name]}"
OUTPUT_DMG="${2:?usage: make_dmg.sh <app-bundle> <output.dmg> [volume-name]}"
VOL_NAME="${3:-SimpleManager}"

if [ ! -d "$APP_BUNDLE" ]; then
    echo "error: app bundle not found: $APP_BUNDLE" >&2
    exit 1
fi

APP_NAME="$(basename "$APP_BUNDLE" .app)"
WORK_DIR="$(mktemp -d -t simplemanager-dmg)"
STAGING="$WORK_DIR/staging"
trap 'rm -rf "$WORK_DIR"' EXIT

echo "==> Staging DMG contents"
mkdir -p "$STAGING"
cp -R "$APP_BUNDLE" "$STAGING/"
ln -s /Applications "$STAGING/Applications"

echo "==> Creating read-write DMG"
rm -f "$OUTPUT_DMG"
hdiutil create \
    -ov \
    -volname "$VOL_NAME" \
    -fs HFS+ \
    -srcfolder "$STAGING" \
    -format UDRW \
    "${OUTPUT_DMG%.dmg}.tmp.dmg" >/dev/null

echo "==> Finalizing as read-only DMG"
rm -f "$OUTPUT_DMG"
hdiutil convert "${OUTPUT_DMG%.dmg}.tmp.dmg" -ov -format UDZO -o "$OUTPUT_DMG" >/dev/null
rm -f "${OUTPUT_DMG%.dmg}.tmp.dmg"

echo "==> Done: $OUTPUT_DMG"
du -h "$OUTPUT_DMG"