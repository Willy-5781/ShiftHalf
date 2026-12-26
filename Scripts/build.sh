#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

destination="$PWD/build"
mkdir -p "$destination"
staging="$(mktemp -d "$destination/.stage.XXXXXXXX")"
trap 'rm -rf -- "$staging"' EXIT

app="$staging/ShiftHalf.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Resources/Info.plist "$app/Contents/"
cp -R Resources/AppIcon.icns Resources/*.lproj "$app/Contents/Resources/"
cp LICENSE "$app/Contents/Resources/LICENSE.txt"
xcrun swiftc -O -whole-module-optimization -target arm64-apple-macosx13.0 \
    -swift-version 5 Sources/*.swift -o "$app/Contents/MacOS/ShiftHalf"
/usr/bin/codesign --force --sign - --options runtime "$app"
/usr/bin/codesign --verify --deep --strict "$app"
# Replace only the build artifact, after the new bundle has passed verification.
if [ -e "$destination/ShiftHalf.app" ]; then
    mv "$destination/ShiftHalf.app" "$staging/old.app"
fi
if ! mv "$app" "$destination/ShiftHalf.app"; then
    if [ -e "$staging/old.app" ]; then mv "$staging/old.app" "$destination/ShiftHalf.app"; fi
    exit 1
fi
printf 'Built %s\n' "$destination/ShiftHalf.app"
