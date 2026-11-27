#!/bin/bash
set -e

echo "=== Building Aristotle (Release) ==="
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_DIR"

xcodebuild -scheme aristotle -configuration Release -destination 'platform=macOS' build

BUILT_APP_PATH=$(xcodebuild -scheme aristotle -configuration Release -showBuildSettings | grep -m 1 " TARGET_BUILD_DIR =" | awk -F ' = ' '{print $2}')/aristotle.app

if [ ! -d "$BUILT_APP_PATH" ]; then
    echo "Error: Built app not found at $BUILT_APP_PATH"
    exit 1
fi

DEST_DIR="/Applications"

echo "=== Installing to $DEST_DIR ==="
killall aristotle 2>/dev/null || true
killall Aristotle 2>/dev/null || true
rm -rf "$HOME/Library/Input Methods/aristotle.app" "$HOME/Library/Input Methods/Aristotle.app"
rm -rf "$DEST_DIR/aristotle.app" "$DEST_DIR/Aristotle.app"
cp -R "$BUILT_APP_PATH" "$DEST_DIR/Aristotle.app"

echo "=== Launching Aristotle ==="
sleep 1
open "$DEST_DIR/Aristotle.app"

echo "=== Done! ==="
echo "Aristotle is installed and running in your macOS menu bar."
echo "Press Option + Space anywhere to open the symbol palette!"
