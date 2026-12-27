#!/bin/bash
# Weekscape. Designed and made by Arham Shah. © 2026 Arham Shah.
# Builds "Weekscape Installer.app" for Apple silicon and Intel Macs (macOS 13 or later). Needs Xcode or the Command Line Tools.
# RELEASE_BASE is where the installer downloads parts from, for example
#   RELEASE_BASE=https://github.com/USER/weekscape/releases/latest/download bash build.sh
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
out="$here/build"
app="$out/Weekscape Installer.app"
rm -rf "$out"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
src="$out/WeekscapeInstaller.swift"
sed "s#__RELEASE_BASE__#${RELEASE_BASE:-__RELEASE_BASE__}#" "$here/WeekscapeInstaller.swift" > "$src"
for arch in arm64 x86_64; do
  swiftc -O -parse-as-library -target "$arch-apple-macos13" -o "$out/WeekscapeInstaller-$arch" "$src"
done
lipo -create "$out/WeekscapeInstaller-arm64" "$out/WeekscapeInstaller-x86_64" -output "$app/Contents/MacOS/WeekscapeInstaller"
cp "$here/Info.plist" "$app/Contents/Info.plist"
cp "$here"/pictures/*.png "$app/Contents/Resources/"
codesign --force --deep --sign - "$app"
(cd "$out" && ditto -c -k --keepParent "Weekscape Installer.app" "Weekscape-Installer-Mac.zip")
echo "Built $app"
