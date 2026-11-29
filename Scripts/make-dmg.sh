#!/usr/bin/env bash

set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
APP_PATH=${1:-"$ROOT/.build/app/Playback.app"}
OUTPUT=${2:-"$ROOT/.build/app/Playback.dmg"}
VOLUME_NAME="Playback"
APP_BUNDLE_NAME=$(basename "$APP_PATH")

[[ -d "$APP_PATH" ]] || { echo "ERROR: $APP_PATH not found" >&2; exit 1; }

WORK=$(mktemp -d "${TMPDIR:-/tmp}/playback-dmg.XXXXXX")
MOUNT=""
cleanup() {
  if [[ -n "$MOUNT" && -d "$MOUNT" ]]; then
    hdiutil detach "$MOUNT" -quiet -force 2>/dev/null || true
  fi
  rm -rf "$WORK"
}
trap cleanup EXIT

STAGING="$WORK/staging"
mkdir -p "$STAGING/.background"
ditto "$APP_PATH" "$STAGING/$APP_BUNDLE_NAME"
ln -s /Applications "$STAGING/Applications"

echo "🎨 Drawing background..."
swift "$ROOT/Scripts/dmg-background.swift" "$WORK"
tiffutil -cathidpicheck "$WORK/background.png" "$WORK/background@2x.png" -out "$STAGING/.background/background.tiff" >/dev/null
if [[ -f "$APP_PATH/Contents/Resources/AppIcon.icns" ]]; then
  cp "$APP_PATH/Contents/Resources/AppIcon.icns" "$STAGING/.VolumeIcon.icns"
fi

echo "💿 Creating disk image..."
SIZE_MB=$(( $(du -sm "$STAGING" | cut -f1) + 32 ))
hdiutil create -quiet -srcfolder "$STAGING" -volname "$VOLUME_NAME" -fs HFS+ -format UDRW -size "${SIZE_MB}m" "$WORK/rw.dmg"
MOUNT=$(hdiutil attach "$WORK/rw.dmg" -readwrite -noverify -noautoopen | awk -F'\t' '/\/Volumes\// {print $NF; exit}')
[[ -n "$MOUNT" ]] || { echo "ERROR: could not mount the disk image" >&2; exit 1; }
DISK_NAME=$(basename "$MOUNT")

if [[ -f "$MOUNT/.VolumeIcon.icns" ]]; then
  SetFile -c icnC "$MOUNT/.VolumeIcon.icns" 2>/dev/null || true
  SetFile -a C "$MOUNT" 2>/dev/null || true
fi

echo "🪟 Arranging the window in Finder..."
osascript <<APPLESCRIPT
tell application "Finder"
  tell disk "$DISK_NAME"
    open
    set current view of container window to icon view
    set toolbar visible of container window to false
    set statusbar visible of container window to false
    set pathbar visible of container window to false
    set sidebar width of container window to 0
    set the bounds of container window to {200, 120, 860, 548}
    set viewOptions to the icon view options of container window
    set arrangement of viewOptions to not arranged
    set icon size of viewOptions to 100
    set text size of viewOptions to 12
    set label position of viewOptions to bottom
    set shows item info of viewOptions to false
    set background picture of viewOptions to file ".background:background.tiff"
    set position of item "$APP_BUNDLE_NAME" of container window to {180, 190}
    set position of item "Applications" of container window to {480, 190}
    set extension hidden of item "$APP_BUNDLE_NAME" to true
    close
    open
    set toolbar visible of container window to false
    set statusbar visible of container window to false
    set pathbar visible of container window to false
    set the bounds of container window to {200, 120, 860, 548}
    update without registering applications
    delay 2
    close
  end tell
end tell
APPLESCRIPT

rm -rf "$MOUNT/.fseventsd"
chmod -Rf go-w "$MOUNT" 2>/dev/null || true
sync
hdiutil detach "$MOUNT" -quiet
MOUNT=""

echo "📦 Compressing..."
rm -f "$OUTPUT"
hdiutil convert -quiet "$WORK/rw.dmg" -format UDZO -imagekey zlib-level=9 -o "$OUTPUT"
echo "✅ $OUTPUT"
