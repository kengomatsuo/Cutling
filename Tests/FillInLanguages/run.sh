#!/bin/bash
# Per language: the finder's date and phone reading, Vision's OCR of the language's own sentence, and the Apple model's locale support (macOS 27).
# Uses the finder with Vision's languages from `FillInFinder.readingLanguages` (set FINDER to a FillInFinder.swift that has it).
set -euo pipefail
cd "$(dirname "$0")"
out=$(mktemp -d)
swiftc -o "$out/lang" ../../Cutling/Placeholders.swift ../../Cutling/FillInEdit.swift ../../Cutling/FillInValueKind.swift \
  "${FINDER:-../../Cutling/FillInFinder.swift}" ../../Cutling/FillInSuggestions.swift main.swift 2>&1 | grep error || true
"$out/lang"
