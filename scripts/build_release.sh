#!/bin/bash
set -euo pipefail

APP_NAME="MarkFlow"
DIST_DIR="dist"
BUNDLE="${DIST_DIR}/${APP_NAME}.app"
DMG_NAME="${APP_NAME}.dmg"

VERSION="${RELEASE_VERSION:-$(git describe --tags --abbrev=0 | sed 's/^v//')}"

echo "▶ Building for arm64..."
swift build -c release --arch arm64

echo "▶ Building for x86_64..."
swift build -c release --arch x86_64

echo "▶ Creating Universal Binary with lipo..."
mkdir -p "${DIST_DIR}/universal"
lipo -create \
  ".build/arm64-apple-macosx/release/${APP_NAME}" \
  ".build/x86_64-apple-macosx/release/${APP_NAME}" \
  -output "${DIST_DIR}/universal/${APP_NAME}"

echo "▶ Assembling ${BUNDLE}..."
rm -rf "${BUNDLE}"
mkdir -p "${BUNDLE}/Contents/MacOS"
mkdir -p "${BUNDLE}/Contents/Resources"
cp "${DIST_DIR}/universal/${APP_NAME}" "${BUNDLE}/Contents/MacOS/"
cp "Info.plist" "${BUNDLE}/Contents/"
cp "AppIcon.icns" "${BUNDLE}/Contents/Resources/"

echo "▶ Ad-hoc signing..."
codesign --sign - --force --deep "${BUNDLE}"

echo "▶ Creating DMG..."
STAGING_DIR="${DIST_DIR}/staging"
rm -rf "${STAGING_DIR}"
mkdir -p "${STAGING_DIR}"
cp -R "${BUNDLE}" "${STAGING_DIR}/"
ln -s /Applications "${STAGING_DIR}/Applications"

hdiutil create \
  -volname "${APP_NAME}" \
  -srcfolder "${STAGING_DIR}" \
  -ov \
  -format UDZO \
  "${DIST_DIR}/${DMG_NAME}"

echo "▶ Generating SHA256..."
cd "${DIST_DIR}"
shasum -a 256 "${DMG_NAME}" > "${DMG_NAME}.sha256"
cat "${DMG_NAME}.sha256"
cd -

echo "✓ Done: ${DIST_DIR}/${DMG_NAME}"
