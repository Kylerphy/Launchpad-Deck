#!/bin/bash
# Build a Release LaunchpadDeck.app and package it into a distributable DMG.
set -e
cd "$(dirname "$0")"

APP_NAME="LaunchpadDeck"
DMG="$(pwd)/${APP_NAME}.dmg"
# Build outside the project folder: the Desktop is iCloud-synced and adds
# extended attributes that break codesign. Use a temp dir instead.
WORK="$(mktemp -d /tmp/lpd_dmg.XXXXXX)"
BUILD_DIR="${WORK}/build"
STAGING="${WORK}/staging"

echo "▸ Building Release…"
xcodebuild -project "${APP_NAME}.xcodeproj" -scheme "${APP_NAME}" \
  -configuration Release -derivedDataPath "${BUILD_DIR}" \
  ARCHS="x86_64 arm64" ONLY_ACTIVE_ARCH=NO \
  ENABLE_HARDENED_RUNTIME=NO \
  CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO \
  build >/dev/null

APP="${BUILD_DIR}/Build/Products/Release/${APP_NAME}.app"
[ -d "$APP" ] || { echo "✗ App non trovata: $APP"; exit 1; }

echo "▸ Preparing DMG…"
rm -f "$DMG"
mkdir -p "$STAGING"
cp -R "$APP" "$STAGING/"
ln -s /Applications "$STAGING/Applications"

# Include the installation guide alongside the app.
GUIDE="$(pwd)/LaunchpadDeck_Installation_Guide.txt"
[ -f "$GUIDE" ] && cp "$GUIDE" "$STAGING/"

hdiutil create -volname "$APP_NAME" -srcfolder "$STAGING" \
  -ov -format UDZO "$DMG" >/dev/null

rm -rf "$WORK"
echo "✓ Fatto: $DMG"
