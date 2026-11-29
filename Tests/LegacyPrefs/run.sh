#!/bin/bash
# Tests for Cutling/Mac/LegacyPrefsMigration.swift (the unsandboxed direct download's one-time settings carry-over), macOS.
set -euo pipefail
cd "$(dirname "$0")"
out=$(mktemp -d)
swiftc -D DIRECT_BUILD -o "$out/legacy-prefs-tests" ../../Cutling/Mac/LegacyPrefsMigration.swift main.swift
"$out/legacy-prefs-tests"
