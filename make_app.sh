#!/bin/bash
set -euo pipefail

APP_NAME="MarkdwnViewer"
BUNDLE="${APP_NAME}.app"

echo "▶ Building release..."
swift build -c release

echo "▶ Assembling ${BUNDLE}..."
rm -rf "${BUNDLE}"
mkdir -p "${BUNDLE}/Contents/MacOS"
mkdir -p "${BUNDLE}/Contents/Resources"

cp ".build/release/${APP_NAME}" "${BUNDLE}/Contents/MacOS/"
cp "Info.plist" "${BUNDLE}/Contents/"

echo "▶ Ad-hoc signing..."
codesign --sign - --force --deep "${BUNDLE}"

echo "✓ Done: ${BUNDLE}"
echo "  Run: open ${BUNDLE}"
