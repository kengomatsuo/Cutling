#!/bin/sh
# Compiles the picker's view-free rules with their checks and runs them.
set -e
here="$(cd "$(dirname "$0")" && pwd)"
out="$(mktemp -d)"
swiftc -o "$out/logic-tests" "$here/../../Cutling/Mac/MacPickerLogic.swift" "$here/main.swift"
"$out/logic-tests"
