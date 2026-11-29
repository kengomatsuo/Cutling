#!/bin/bash
# Tests for Cutling/GridReorder.swift (the grid drag's pure order rules), macOS, no Xcode target needed.
set -euo pipefail
cd "$(dirname "$0")"
out=$(mktemp -d)
swiftc -o "$out/grid-reorder-tests" ../../Cutling/GridReorder.swift main.swift
"$out/grid-reorder-tests"
