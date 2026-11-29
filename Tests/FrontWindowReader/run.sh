#!/bin/bash
# Reads the front window of a running app through Accessibility with the direct download's reader, and prints what the finder
# makes of it. Needs Accessibility for the shell, and a window you made with test data (never a real conversation).
#   bash Tests/FrontWindowReader/run.sh com.apple.TextEdit        # the window that app has focused
set -euo pipefail
cd "$(dirname "$0")"
out=$(mktemp -d)
swiftc -D DIRECT_BUILD -o "$out/reader" ../../Cutling/Mac/FrontWindowReader.swift ../../Cutling/Placeholders.swift ../../Cutling/FillInEdit.swift \
  ../../Cutling/FillInValueKind.swift ../../Cutling/FillInFinder.swift ../../Cutling/FillInSuggestions.swift Stubs.swift main.swift
"$out/reader" "$@"
