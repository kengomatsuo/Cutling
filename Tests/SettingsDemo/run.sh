#!/bin/bash
# Tests for Cutling/SettingsDemoScript.swift (REL-65, REL-67), macOS, no Xcode target needed.
set -euo pipefail
cd "$(dirname "$0")"
out=$(mktemp -d)
swiftc -O -o "$out/settings-demo-tests" ../../Cutling/SettingsDemoScript.swift main.swift
"$out/settings-demo-tests" "$(cd ../.. && pwd)"
