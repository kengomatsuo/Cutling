#!/bin/bash
# Tests for Cutling/DisplayImage.swift against the real ImageIO, macOS, no Xcode target needed.
set -euo pipefail
cd "$(dirname "$0")"
out=$(mktemp -d)
swiftc -o "$out/display-image-tests" ../../Cutling/DisplayImage.swift main.swift
"$out/display-image-tests"
