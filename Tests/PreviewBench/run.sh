#!/bin/bash
# Per-draw cost of a preview, before (the tree's RichText.swift as it was, given as $1) and after (this tree).
#   Tests/PreviewBench/run.sh              # after: this tree
#   Tests/PreviewBench/run.sh <old tree>   # before: a tree whose previews are cut and parsed in every draw
set -euo pipefail
cd "$(dirname "$0")"
out=$(mktemp -d)
if [ $# -gt 0 ]; then
  swiftc -O -D OLD -o "$out/bench" "$1/Cutling/RichText.swift" "$1/Cutling/DisplayText.swift" ../RichText/stub.swift main.swift 2>&1 | grep error || true
else
  swiftc -O -o "$out/bench" ../../Cutling/RichText.swift ../../Cutling/DisplayText.swift ../RichText/stub.swift main.swift 2>&1 | grep error || true
fi
"$out/bench"
