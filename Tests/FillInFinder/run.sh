#!/bin/bash
# Tests for Cutling/FillInFinder.swift and FillInValueKind.swift (smart fill-ins), macOS, no Xcode target needed.
# The corpus is docs/research/smart-fill-ins/code/corpus. Every check runs twice: the newer detector (this Mac) and NSDataDetector (macOS 15, iOS 17).
set -euo pipefail
cd "$(dirname "$0")"
out=$(mktemp -d)
swiftc -o "$out/finder-tests" ../../Cutling/Placeholders.swift ../../Cutling/FillInEdit.swift ../../Cutling/FillInValueKind.swift \
  ../../Cutling/FillInFinder.swift ../../Cutling/FillInSuggestions.swift main.swift
"$out/finder-tests"
