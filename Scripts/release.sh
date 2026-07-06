#!/usr/bin/env bash
# Build, package, and checksum a SimpleManager release.
# Outputs a DMG (with drag-to-Applications layout) and a SHA-256 checksum.
# Usage: ./Scripts/release.sh [version]   (default: 1.0.0)
set -euo pipefail

APP_NAME="SimpleManager"
VERSION="${1:-1.0.0}"
TAG="v${VERSION}"
DIST_DIR=".build/dist"
APP_BUNDLE=".build/app/${APP_NAME}.app"
DMG_PATH="${DIST_DIR}/${APP_NAME}-${TAG}.dmg"
CHECKSUM_PATH="${DIST_DIR}/${APP_NAME}-${TAG}.dmg.sha256"

echo "==> Building ${APP_NAME} ${TAG}"
./Scripts/build_app.sh

echo "==> Packaging into ${DMG_PATH}"
mkdir -p "${DIST_DIR}"
rm -f "${DMG_PATH}" "${CHECKSUM_PATH}"
./Scripts/make_dmg.sh "${APP_BUNDLE}" "${DMG_PATH}" "${APP_NAME} ${TAG}"

echo "==> Generating checksum"
shasum -a 256 "${DMG_PATH}" | awk '{print $1}' > "${CHECKSUM_PATH}"

echo ""
echo "==> Release artifacts ready:"
ls -lh "${DMG_PATH}" "${CHECKSUM_PATH}"
echo ""
echo "    DMG:      ${DMG_PATH}"
echo "    Checksum: ${CHECKSUM_PATH}"
echo ""
echo "==> To create a GitHub release:"
echo "    gh release create ${TAG} '${DMG_PATH}' '${CHECKSUM_PATH}' --title '${TAG}' --generate-notes"
echo ""
echo "    Or via the web UI:"
echo "    https://github.com/aredtech/simple-manager/releases/new"
echo "    Tag: ${TAG}"
echo "    Attach: ${DMG_PATH} and ${CHECKSUM_PATH}"