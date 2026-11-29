#!/bin/bash
# Label words in every language (ASG121), macOS, no Xcode target needed.
set -euo pipefail
cd "$(dirname "$0")"
out=$(mktemp -d)
swiftc -o "$out/labels" ../../Cutling/FillInValueKind.swift main.swift
"$out/labels"
