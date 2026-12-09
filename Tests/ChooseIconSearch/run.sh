#!/bin/bash
# Tests for Cutling/ShortcutsSymbolCatalog.swift (Choose Icon's symbols and its search), macOS, no Xcode target needed.
set -euo pipefail
cd "$(dirname "$0")"
out=$(mktemp -d)
swiftc -o "$out/choose-icon-search-tests" ../../Cutling/ShortcutsSymbolCatalog.swift main.swift
# The catalog is read from ShortcutsSymbols.json beside the program, as the app reads it from its bundle.
cp ../../Cutling/ShortcutsSymbols.json "$out/"
"$out/choose-icon-search-tests"
