#!/bin/bash
# Tests for Cutling/DisplayText.swift (what a read-only line draws of a stored string), macOS, no Xcode target needed.
set -euo pipefail
cd "$(dirname "$0")"
out=$(mktemp -d)
swiftc -o "$out/display-text-tests" ../../Cutling/DisplayText.swift main.swift
"$out/display-text-tests"
