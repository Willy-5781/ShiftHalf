#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
./Scripts/build.sh
version="$(/usr/bin/plutil -extract CFBundleShortVersionString raw Resources/Info.plist)"
mkdir -p dist
archive="ShiftHalf-v${version}-macOS-arm64.zip"
/usr/bin/ditto -c -k --keepParent --norsrc build/ShiftHalf.app "dist/$archive"
(
    cd dist
    /usr/bin/shasum -a 256 "$archive" > SHA256SUMS.txt
    /usr/bin/shasum -a 256 -c SHA256SUMS.txt
)
