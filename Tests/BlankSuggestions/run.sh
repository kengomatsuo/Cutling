#!/bin/bash
# Tests for Cutling/BlankSuggestions.swift (the editor's Suggested Blanks), macOS, no Xcode target needed.
set -euo pipefail
cd "$(dirname "$0")"
out=$(mktemp -d)
swiftc -o "$out/blank-tests" ../../Cutling/Placeholders.swift ../../Cutling/FillInEdit.swift ../../Cutling/FillInValueKind.swift \
  ../../Cutling/FillInFinder.swift ../../Cutling/BlankSuggestions.swift main.swift
"$out/blank-tests"
