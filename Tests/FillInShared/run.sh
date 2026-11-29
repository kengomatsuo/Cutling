#!/bin/bash
# Tests for Cutling/FillInShared.swift (the 10-minute file the keyboard reads), macOS, no Xcode target needed.
set -euo pipefail
cd "$(dirname "$0")"
out=$(mktemp -d)
swiftc -o "$out/shared-tests" ../../Cutling/FillInValueKind.swift ../../Cutling/Placeholders.swift ../../Cutling/FillInEdit.swift ../../Cutling/FillInShared.swift main.swift
"$out/shared-tests"
