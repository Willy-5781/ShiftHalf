#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
scratch="$(mktemp -d "${TMPDIR:-/tmp}/shifthalf-test.XXXXXXXX")"
trap 'rm -rf -- "$scratch"' EXIT
xcrun swiftc -O Sources/Engine.swift Tests/Tests.swift -o "$scratch/ShiftHalfTest"
"$scratch/ShiftHalfTest" "$@"
