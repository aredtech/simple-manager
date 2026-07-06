#!/usr/bin/env bash
# Build, package, and checksum a SimpleManager release.
# Usage: ./Scripts/release.sh [version]   (default: 1.0.0)
set -euo pipefail

APP_NAME="SimpleManager"
VERSION="${1:-1.0.0}"
TAG="v${VERSION}"
DIST_DIR=".build/dist"
APP_BUNDLE=".build/app/${APP_NAME}.app"
ZIP_PATH="${DIST_DIR}/${APP_NAME}-${TAG}.zip"
CHECKSUM_PATH="${DIST_DIR}/${APP_NAME}-${TAG}.zip.sha256"

echo "==> Building ${APP_NAME} ${TAG}"
./Scripts/build_app.sh

echo "==> Packaging into ${ZIP_PATH}"
mkdir -p "${DIST_DIR}"
rm -f "${ZIP_PATH}" "${CHECKSUM_PATH}"
cd "$(dirname "${APP_BUNDLE}")"
zip -ryX "${OLDPWD}/${ZIP_PATH}" "$(basename "${APP_BUNDLE}")" -x "*.DS_Store"
cd "${OLDPWD}"

echo "==> Generating checksum"
shasum -a 256 "${ZIP_PATH}" | awk '{print $1}' > "${CHECKSUM_PATH}"

echo ""
echo "==> Release artifacts ready:"
ls -lh "${ZIP_PATH}" "${CHECKSUM_PATH}"
echo ""
echo "    Zip:      ${ZIP_PATH}"
echo "    Checksum: ${CHECKSUM_PATH}"
echo ""
echo "==> To create a GitHub release:"
echo "    gh release create ${TAG} '${ZIP_PATH}' '${CHECKSUM_PATH}' --title '${TAG}' --generate-notes"
echo ""
echo "    Or via the web UI:"
echo "    https://github.com/aredtech/simple-manager/releases/new"
echo "    Tag: ${TAG}"
echo "    Attach: ${ZIP_PATH} and ${CHECKSUM_PATH}"