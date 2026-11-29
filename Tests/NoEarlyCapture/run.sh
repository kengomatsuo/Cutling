#!/bin/bash
# SF5: no ScreenCaptureKit, CGWindowList image or screen-access request call exists outside the picture reader, and the access
# request is called from one place only (the second card's Continue). Fails with the offending lines.
set -euo pipefail
cd "$(dirname "$0")/../.."
bad=$(grep -rnE "SCShareableContent|SCScreenshotManager|SCStream|CGWindowListCreateImage|CGRequestScreenCaptureAccess|CGDisplayCreateImage" Cutling CutlingKeyboard CutlingShare CutlingAction --include='*.swift' | grep -v "^Cutling/Mac/WindowPictureReader.swift" | grep -v '^\S*:[0-9]*:\s*//' || true)
if [ -n "$bad" ]; then echo "FAIL capture calls outside WindowPictureReader.swift:"; echo "$bad"; exit 1; fi
calls=$(grep -rn "WindowPictureReader.requestAccess()" Cutling --include='*.swift' | wc -l | tr -d ' ')
if [ "$calls" != "1" ]; then echo "FAIL requestAccess called from $calls places, want 1"; exit 1; fi
echo "ALL PASS"
