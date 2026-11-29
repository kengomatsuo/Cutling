#!/bin/bash
# Tests for Cutling/PictureReader.swift on pictures drawn here (a chat, an address, an order, a QR code, a photo, a Tamil chat,
# a group, a number in the bar), macOS, no Xcode target needed. PICTURES=<dir> keeps the drawn pictures.
set -euo pipefail
cd "$(dirname "$0")"
out=$(mktemp -d)
swiftc -O -o "$out/reader-tests" ../../Cutling/FillInValueKind.swift ../../Cutling/Placeholders.swift ../../Cutling/FillInEdit.swift \
  ../../Cutling/FillInFinder.swift ../../Cutling/PictureReader.swift corpus.swift main.swift
"$out/reader-tests"
