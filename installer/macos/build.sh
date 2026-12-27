#!/bin/bash
# Glyde. Designed and made by Arham Shah. © 2026 Arham Shah.
# Builds "Glyde Installer.app" for Apple silicon and Intel Macs (macOS 13 or later) and packs it as
# Glyde-Installer-Mac.dmg, with an Applications shortcut and the Glyde background.
# Needs Xcode or the Command Line Tools. For the styled window it uses create-dmg (brew install create-dmg);
# without it the .dmg still has the app and the Applications shortcut, on a plain background.
# Every part is packed inside the app, so it downloads nothing.
#   bash build.sh                                          free edition: the lock screen only (this is what goes on GitHub)
#   EDITION=full PAID_PARTS=/path/to/zips bash build.sh    full edition: also packs the paid parts, for Gumroad and testers.
#     PAID_PARTS holds Glyde-Mac.zip (wallpaper), Glyde-Clock-Mac.zip (screen saver) and Glyde-Widgets-Mac.zip.
#     Never put the full edition or the paid zips on GitHub.
# The lock screen zip is made from ../../lockscreen, or taken from LOCKSCREEN_ZIP if that is set.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
out="$here/build"
app="$out/Glyde Installer.app"
edition="${EDITION:-free}"
if [ "$edition" = full ]; then dmg="$out/Glyde-Installer-Mac-Full.dmg"; flags=(-D FULL); else dmg="$out/Glyde-Installer-Mac.dmg"; flags=(); fi
rm -rf "$out"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources/parts"
src="$here/GlydeInstaller.swift"
for arch in arm64 x86_64; do
  swiftc -O -parse-as-library ${flags[@]+"${flags[@]}"} -target "$arch-apple-macos13" -o "$out/GlydeInstaller-$arch" "$src" "$here/BubbleDigits.swift"
done
lipo -create "$out/GlydeInstaller-arm64" "$out/GlydeInstaller-x86_64" -output "$app/Contents/MacOS/GlydeInstaller"
cp "$here/Info.plist" "$app/Contents/Info.plist"
cp "$here"/pictures/*.png "$app/Contents/Resources/"

# The parts, packed inside the app
parts="$app/Contents/Resources/parts"
if [ -n "${LOCKSCREEN_ZIP:-}" ]; then
  cp "$LOCKSCREEN_ZIP" "$parts/Glyde-Lockscreen.zip"
else
  lsdir="$out/Glyde-Lockscreen"; mkdir -p "$lsdir"
  cp -R "$here/../../lockscreen/images" "$here/../../lockscreen/today.html" "$here/../../lockscreen/set-windows-lockscreen.ps1" "$here/../../lockscreen/README.md" "$here/../../LICENSE" "$lsdir/"
  (cd "$out" && ditto -c -k --keepParent Glyde-Lockscreen "$parts/Glyde-Lockscreen.zip")
fi
if [ "$edition" = full ]; then
  : "${PAID_PARTS:?Set PAID_PARTS to the folder with the paid zips}"
  for z in Glyde-Mac.zip Glyde-Clock-Mac.zip Glyde-Widgets-Mac.zip; do
    if [ -f "$PAID_PARTS/$z" ]; then cp "$PAID_PARTS/$z" "$parts/"; else echo "Note: $z not found, so that part won't be in this build."; fi
  done
fi
iconutil -c icns "$here/AppIcon.iconset" -o "$app/Contents/Resources/AppIcon.icns"
codesign --force --deep --sign - "$app"

# The disk image
stage="$out/dmg"
mkdir -p "$stage"
cp -R "$app" "$stage/"
if command -v create-dmg >/dev/null; then
  create-dmg --volname "Glyde" --background "$here/dmg/background.png" \
    --window-pos 200 120 --window-size 660 420 --icon-size 112 --volicon "$app/Contents/Resources/AppIcon.icns" \
    --icon "Glyde Installer.app" 170 210 --hide-extension "Glyde Installer.app" \
    --app-drop-link 490 210 --no-internet-enable "$dmg" "$stage" || true
fi
if [ ! -f "$dmg" ]; then
  ln -s /Applications "$stage/Applications"
  hdiutil create -volname "Glyde" -srcfolder "$stage" -ov -format UDZO "$dmg"
fi
echo "Built $app"
echo "Disk image: $dmg"
