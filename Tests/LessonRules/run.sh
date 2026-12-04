#!/bin/bash
# Tests for Cutling/LessonRules.swift (the four lessons' pure rules), macOS, no Xcode target needed.
set -euo pipefail
cd "$(dirname "$0")"
out=$(mktemp -d)
swiftc -o "$out/lesson-rules-tests" ../../Cutling/LessonRules.swift ../../Cutling/Placeholders.swift ../../Cutling/FillInEdit.swift ../../Cutling/FillInValueKind.swift main.swift
"$out/lesson-rules-tests"
