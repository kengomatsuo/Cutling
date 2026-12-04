#!/bin/bash
# Tests for Cutling/ShortcutTeaching.swift (REL-66), macOS, no Xcode target needed.
set -euo pipefail
cd "$(dirname "$0")"
out=$(mktemp -d)
swiftc -O -o "$out/teaching-tests" ../../Cutling/ShortcutTeaching.swift main.swift
"$out/teaching-tests"
