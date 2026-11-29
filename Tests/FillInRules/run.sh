#!/bin/bash
# Tests for CutlingKeyboard/FillInRules.swift, the fill-in rules the keyboard and the Messages app share: the sentence's
# trims, the finished text and the values offered. macOS, no Xcode target needed; FillInMemory and FillInClock are stubbed.
set -euo pipefail
cd "$(dirname "$0")"
out=$(mktemp -d)
swiftc -o "$out/rules-tests" ../../Cutling/FillInValueKind.swift ../../Cutling/Placeholders.swift ../../Cutling/FillInEdit.swift \
  ../../Cutling/FillInShared.swift ../../Cutling/FillInSuggestions.swift ../../Cutling/FillInFinder.swift ../../Cutling/ShortcutResults.swift \
  ../../CutlingKeyboard/FillInRules.swift main.swift
"$out/rules-tests"
