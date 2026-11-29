#!/bin/bash
# Tests for Cutling/GridColumns.swift (the grid's column maths), macOS, no Xcode target needed.
set -euo pipefail
cd "$(dirname "$0")"
out=$(mktemp -d)
swiftc -o "$out/grid-columns-tests" ../../Cutling/GridColumns.swift main.swift
"$out/grid-columns-tests"
