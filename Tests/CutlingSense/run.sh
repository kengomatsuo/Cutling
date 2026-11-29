#!/bin/bash
# Apple's on-device model reading cutlings (ASG121). Needs an Apple Intelligence Mac on macOS 26 or later.
set -euo pipefail
cd "$(dirname "$0")"
out=$(mktemp -d)
swiftc -parse-as-library -D MAIN_APP -D SENSE_TEST -o "$out/sense" ../../Cutling/FillInValueKind.swift ../../Cutling/CutlingSense.swift main.swift
"$out/sense"
