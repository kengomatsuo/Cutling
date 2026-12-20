#!/bin/bash
# Prints how CodeDetector reads sample snippets on this Mac (uses the on-device model when available).
set -euo pipefail
cd "$(dirname "$0")"
out=$(mktemp -d)
swiftc -o "$out/code-detector" ../../Cutling/CodeDetector.swift ../../Cutling/RichText.swift ../../Cutling/Placeholders.swift ../../Cutling/FillInEdit.swift ../../Cutling/FillInValueKind.swift stub.swift ../../Cutling/DisplayText.swift main.swift
"$out/code-detector"
