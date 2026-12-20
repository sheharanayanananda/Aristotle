#!/bin/bash
set -euo pipefail

VERSION="${1:-v1.0}"
APP_NAME="Aristotle"
SCHEME="aristotle"
BUILD_DIR="build"
ARCHIVE_PATH="$BUILD_DIR/$APP_NAME.xcarchive"
STAGING_DIR="$BUILD_DIR/dmg-staging"
DMG_PATH="$BUILD_DIR/$APP_NAME-$VERSION.dmg"

echo "=== Building $APP_NAME ($VERSION) ==="
rm -rf "$ARCHIVE_PATH" "$STAGING_DIR" "$DMG_PATH"
mkdir -p "$BUILD_DIR" "$STAGING_DIR"

xcodebuild archive \
  -scheme "$SCHEME" \
  -configuration Release \
  -destination "platform=macOS" \
  -archivePath "$ARCHIVE_PATH" \
  -quiet

APP_PATH="$ARCHIVE_PATH/Products/Applications/aristotle.app"
if [ ! -d "$APP_PATH" ]; then
  APP_PATH=$(find "$ARCHIVE_PATH/Products/Applications" -maxdepth 1 -name "*.app" | head -n 1)
fi

if [ -z "$APP_PATH" ] || [ ! -d "$APP_PATH" ]; then
  echo "Error: Could not find built .app in $ARCHIVE_PATH/Products/Applications"
  exit 1
fi

echo "=== Staging DMG contents ==="
cp -R "$APP_PATH" "$STAGING_DIR/$APP_NAME.app"
ln -s /Applications "$STAGING_DIR/Applications"

echo "=== Creating $DMG_PATH ==="
hdiutil create \
  -volname "$APP_NAME" \
  -srcfolder "$STAGING_DIR" \
  -ov -format UDZO \
  "$DMG_PATH"

rm -rf "$STAGING_DIR"

echo "=== Verifying $DMG_PATH ==="
hdiutil verify "$DMG_PATH"

echo "=== Done: $DMG_PATH ==="
