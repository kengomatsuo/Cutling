#!/bin/bash
# Tests for Cutling/CutlingWords.swift (ASG121), macOS, no Xcode target needed.
set -euo pipefail
cd "$(dirname "$0")"
out=$(mktemp -d)
swiftc -O -D WORDS_TEST -o "$out/words-tests" ../../Cutling/CutlingWords.swift main.swift
"$out/words-tests"
