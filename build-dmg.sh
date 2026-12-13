#!/bin/zsh
set -euo pipefail

TASK_ROOT="$(cd "$(dirname "$0")" && pwd)"
OUTPUT_DIR="$TASK_ROOT/dist"
APP_PATH="$OUTPUT_DIR/Time Projector.app"
DMG_PATH="$OUTPUT_DIR/Time-Projector.dmg"
ICONSET_PATH="$(mktemp -d)/AppIcon.iconset"

cleanup() { rm -rf "${ICONSET_PATH%/AppIcon.iconset}"; }
trap cleanup EXIT

rm -rf "$APP_PATH" "$DMG_PATH"
mkdir -p "$APP_PATH/Contents/MacOS" "$APP_PATH/Contents/Resources" "$ICONSET_PATH"

for size in 16 32 128 256 512; do
  sips -z "$size" "$size" "$TASK_ROOT/NativeApp/Assets/AppIcon.png" --out "$ICONSET_PATH/icon_${size}x${size}.png" >/dev/null
  doubled=$((size * 2))
  sips -z "$doubled" "$doubled" "$TASK_ROOT/NativeApp/Assets/AppIcon.png" --out "$ICONSET_PATH/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET_PATH" -o "$APP_PATH/Contents/Resources/AppIcon.icns"

swiftc -O -parse-as-library -framework Cocoa \
  "$TASK_ROOT/Sources/TimeProjector/Models.swift" \
  "$TASK_ROOT/Sources/TimeProjector/SharedConfig.swift" \
  "$TASK_ROOT/NativeApp/TimeProjector.swift" \
  -o "$APP_PATH/Contents/MacOS/TimeProjector"

cp "$TASK_ROOT/NativeApp/Info.plist" "$APP_PATH/Contents/Info.plist"
hdiutil create -volname "Time Projector" -srcfolder "$APP_PATH" -ov -format UDZO "$DMG_PATH"

echo "Created: $DMG_PATH"
