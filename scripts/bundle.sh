#!/bin/bash
# Builds build/Agares.app and signs it.
#   bundle.sh install   also copies it to /Applications and launches it
#   bundle.sh dmg       also writes build/Agares-<version>.dmg (needs create-dmg)
# The release workflow sets SWIFT_BUILD_FLAGS for a universal binary.
set -euo pipefail
cd "$(dirname "$0")/.."

APP=build/Agares.app
ICONSET=build/AppIcon.iconset
# shellcheck disable=SC2206  # SWIFT_BUILD_FLAGS is split into words on purpose
FLAGS=(-c release ${SWIFT_BUILD_FLAGS:-})

swift build "${FLAGS[@]}"

rm -rf "$APP" "$ICONSET"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$ICONSET"
cp "$(swift build "${FLAGS[@]}" --show-bin-path)/Agares" "$APP/Contents/MacOS/Agares"
cp Resources/Info.plist "$APP/Contents/Info.plist"

for size in 16 32 128 256 512; do
  sips -s format png -z "$size" "$size" Resources/icon.svg --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
  sips -s format png -z $((size * 2)) $((size * 2)) Resources/icon.svg --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"

# Always the same certificate: macOS ties the Accessibility permission to the signer.
codesign --force --sign "Agares Dev" --identifier com.quyennguyenvu.agares "$APP"
codesign --verify --strict --verbose=2 "$APP"

case "${1:-}" in
  install)
    pkill -x Agares || true
    # LaunchServices keeps listing the old instance for a moment after its process is gone, and
    # "open" fails with error -600 or -609 until it stops. Waiting for the process alone is not enough.
    while [ -n "$(lsappinfo find bundleID=com.quyennguyenvu.agares)" ]; do sleep 0.1; done
    rm -rf /Applications/Agares.app
    cp -R "$APP" /Applications/Agares.app
    open /Applications/Agares.app
    ;;
  dmg)
    VERSION=$(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)
    STAGE=build/dmg
    DMG="build/Agares-$VERSION.dmg"
    rm -rf "$STAGE" "$DMG"
    mkdir -p "$STAGE"
    cp -R "$APP" "$STAGE/"
    # One TIFF holding both sizes, so the arrow is sharp on Retina screens too.
    BG=build/dmg-background
    sips -s format png -z 380 540 Resources/dmg-background.svg --out "$BG.png" >/dev/null
    sips -s format png -z 760 1080 Resources/dmg-background.svg --out "$BG@2x.png" >/dev/null
    tiffutil -cathidpicheck "$BG.png" "$BG@2x.png" -out "$BG.tiff"
    # Without a saved layout Finder sorts the icons by name, so the app and the Applications
    # shortcut it is dragged onto are placed explicitly.
    create-dmg --volname Agares --volicon "$APP/Contents/Resources/AppIcon.icns" --background "$BG.tiff" \
      --window-size 540 380 --icon-size 128 \
      --icon Agares.app 140 190 --app-drop-link 400 190 \
      "$DMG" "$STAGE"
    ;;
esac
