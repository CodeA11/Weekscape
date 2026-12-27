#!/bin/bash
# Glyde. Designed and made by Arham Shah. © 2026 Arham Shah.
# Builds "Glyde Installer.app" for Apple silicon and Intel Macs (macOS 13 or later) and packs it as
# Glyde-Installer-Mac.dmg, with an Applications shortcut and the Glyde background.
# Needs Xcode or the Command Line Tools. For the styled window it uses create-dmg (brew install create-dmg);
# without it the .dmg still has the app and the Applications shortcut, on a plain background.
# RELEASE_BASE is where the installer downloads parts from, for example
#   RELEASE_BASE=https://github.com/CodeA11/glyde/releases/latest/download bash build.sh
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
out="$here/build"
app="$out/Glyde Installer.app"
dmg="$out/Glyde-Installer-Mac.dmg"
rm -rf "$out"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
src="$out/GlydeInstaller.swift"
sed "s#__RELEASE_BASE__#${RELEASE_BASE:-__RELEASE_BASE__}#" "$here/GlydeInstaller.swift" > "$src"
for arch in arm64 x86_64; do
  swiftc -O -parse-as-library -target "$arch-apple-macos13" -o "$out/GlydeInstaller-$arch" "$src" "$here/BubbleDigits.swift"
done
lipo -create "$out/GlydeInstaller-arm64" "$out/GlydeInstaller-x86_64" -output "$app/Contents/MacOS/GlydeInstaller"
cp "$here/Info.plist" "$app/Contents/Info.plist"
cp "$here"/pictures/*.png "$app/Contents/Resources/"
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
