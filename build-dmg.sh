#!/bin/zsh
set -euo pipefail

TASK_ROOT="$(cd "$(dirname "$0")" && pwd)"
OUTPUT_DIR="$TASK_ROOT/dist"
APP_PATH="$OUTPUT_DIR/Time Projector.app"
DMG_PATH="$OUTPUT_DIR/Time-Projector.dmg"

rm -rf "$APP_PATH" "$DMG_PATH"
mkdir -p "$APP_PATH/Contents/MacOS"

swiftc -O -parse-as-library -framework Cocoa \
  "$TASK_ROOT/Sources/TimeProjector/Models.swift" \
  "$TASK_ROOT/Sources/TimeProjector/SharedConfig.swift" \
  "$TASK_ROOT/NativeApp/TimeProjector.swift" \
  -o "$APP_PATH/Contents/MacOS/TimeProjector"

cp "$TASK_ROOT/NativeApp/Info.plist" "$APP_PATH/Contents/Info.plist"
hdiutil create -volname "Time Projector" -srcfolder "$APP_PATH" -ov -format UDZO "$DMG_PATH"

echo "Created: $DMG_PATH"
