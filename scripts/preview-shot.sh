#!/bin/bash
# Renders a SwiftUI #Preview with Xcode's RenderPreview, settled for 2 s, and copies the image to <out.png>.
# Usage: scripts/preview-shot.sh <Cutling/File.swift> <out.png> [preview index]
set -eu
W=$(bun ~/.claude/scripts/xcode-mcp.ts call XcodeListWorkspaces '{}' 2>/dev/null | grep -o 'workspace-[A-Za-z0-9]*' | head -1)
# Render on the "Cutling Preview" simulator (an iPhone 18 Pro Max on iOS 27.2), never the device queue's pool, whose
# simulators other runs are using; Xcode forgets its destination when it reopens the project.
bun ~/.claude/scripts/xcode-mcp.ts call XcodeSwitchRunDestination "{\"workspaceIdentifier\":\"$W\",\"displayTitle\":\"Cutling Preview\"}" >/dev/null 2>&1
args="{\"sourceFilePath\":\"$1\",\"workspaceIdentifier\":\"$W\",\"displayMode\":\"interactive\",\"snapshotDelay\":2,\"timeout\":280,\"previewDefinitionIndexInFile\":${3:-0}}"
out=$(bun ~/.claude/scripts/limit.ts 300 bun ~/.claude/scripts/xcode-mcp.ts call RenderPreview "$args" 2>&1)
f=$(echo "$out" | grep -o '"path":"[^"]*png"' | head -1 | sed 's/"path":"//;s/"$//;s/\\//g')
[ -n "$f" ] || { echo "$out" | tail -5; exit 1; }
cp "$f" "$2"; echo "$2"
