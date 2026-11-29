#!/bin/bash
# Packs the Release build into build/Diktat-<version>.dmg with a drag-to-Applications window.
# Only system tools: hdiutil, and Finder (AppleScript) for the window layout.
set -euo pipefail
cd "$(dirname "$0")/.."

APP=App/DerivedData/Build/Products/Release/Diktat.app
[ -d "$APP" ] || { echo "Chybí $APP, spusť make release-app" >&2; exit 1; }
VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" "$APP/Contents/Info.plist")
WORK=build/dmg
STAGE=$WORK/stage
RW=$WORK/rw.dmg
DMG=build/Diktat-$VERSION.dmg
VOLUME="Diktat $VERSION"

rm -rf "$WORK" "$DMG"
mkdir -p "$STAGE/.background"
ditto "$APP" "$STAGE/Diktat.app"
ln -s /Applications "$STAGE/Applications"
swift scripts/dmg/background.swift "$WORK"
tiffutil -cathidpicheck "$WORK/background.png" "$WORK/background@2x.png" -out "$STAGE/.background/background.tiff"
cp "$APP/Contents/Resources/AppIcon.icns" "$STAGE/.VolumeIcon.icns"

hdiutil create -quiet -srcfolder "$STAGE" -volname "$VOLUME" -fs HFS+ -format UDRW -size 400m "$RW"
MOUNT=$(hdiutil attach -readwrite -noverify -noautoopen "$RW" | awk -F'\t' '/\/Volumes\//{print $NF}')
trap 'hdiutil detach -quiet "$MOUNT" 2>/dev/null || true' EXIT
SetFile -a C "$MOUNT"  # use .VolumeIcon.icns

osascript <<APPLESCRIPT
tell application "Finder"
    tell disk "$VOLUME"
        open
        set current view of container window to icon view
        set toolbar visible of container window to false
        set statusbar visible of container window to false
        set the bounds of container window to {200, 120, 860, 540}
        set opts to the icon view options of container window
        set arrangement of opts to not arranged
        set icon size of opts to 128
        set text size of opts to 13
        set background picture of opts to file ".background:background.tiff"
        set position of item "Diktat.app" of container window to {170, 190}
        set position of item "Applications" of container window to {490, 190}
        update without registering applications
        delay 1
        close
    end tell
end tell
APPLESCRIPT

sync
hdiutil detach -quiet "$MOUNT"
trap - EXIT
hdiutil convert -quiet "$RW" -format UDZO -imagekey zlib-level=9 -o "$DMG"
rm -rf "$WORK"
echo "$DMG"
