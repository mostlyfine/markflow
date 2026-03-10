#!/bin/bash
set -euo pipefail

APP_NAME="MarkFlow"
DIST_DIR="dist"
BUNDLE="${DIST_DIR}/${APP_NAME}.app"

echo "▶ Building release..."
swift build -c release

echo "▶ Assembling ${BUNDLE}..."
rm -rf "${DIST_DIR}"
mkdir -p "${BUNDLE}/Contents/MacOS"
mkdir -p "${BUNDLE}/Contents/Resources"

cp ".build/release/${APP_NAME}" "${BUNDLE}/Contents/MacOS/"
cp "Info.plist" "${BUNDLE}/Contents/"
cp "AppIcon.icns" "${BUNDLE}/Contents/Resources/"

echo "▶ Ad-hoc signing..."
codesign --sign - --force --deep "${BUNDLE}"

echo "▶ Registering with Launch Services..."
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "${BUNDLE}"

echo "✓ Done: ${BUNDLE}"
echo "  Run: open ${BUNDLE}"
