#!/bin/bash
# Compiles the app's fill-in logic with scripts/logic-check/main.swift for this Mac and runs every case.
set -e
repo="$(cd "$(dirname "$0")/../.." && pwd)"
out="${TMPDIR:-/tmp}/cutling-logic-check"
mkdir -p "$out"
xcrun swiftc -O -swift-version 6 -default-isolation MainActor -module-name LogicCheck -o "$out/logic-check" \
  "$repo/Cutling/Placeholders.swift" "$repo/Cutling/ShortcutResults.swift" "$repo/Cutling/FillInValueKind.swift" \
  "$repo/scripts/logic-check/main.swift"
"$out/logic-check"
