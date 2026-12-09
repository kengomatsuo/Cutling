#!/bin/bash
# Renders a SwiftUI #Preview with Xcode's RenderPreview, settled for 2 s, and copies the image to <out.png>.
# Usage: scripts/preview-shot.sh <Cutling/File.swift> <out.png> [preview index]
set -eu
ws() { bun ~/.claude/scripts/xcode-mcp.ts call XcodeListWorkspaces '{}' 2>/dev/null | grep -o 'workspace-[A-Za-z0-9]*' | head -1; }
W=$(ws)
# Xcode may have been closed since the last render: open the project and wait for its workspace.
if [ -z "$W" ]; then
  "$(xcode-select -p)/usr/bin/mcp-server" open "$(cd "$(dirname "$0")/.." && pwd)/Cutling.xcodeproj" >/dev/null 2>&1
  for _ in $(seq 1 45); do W=$(ws); [ -n "$W" ] && break; sleep 2; done
fi
# An iOS destination, since Xcode forgets it when it reopens the project and the Mac one compiles iOS previews out. The
# preview itself runs on Xcode's own preview simulators (UserData/Previews), not on the device queue's pool.
bun ~/.claude/scripts/xcode-mcp.ts call XcodeSwitchRunDestination "{\"workspaceIdentifier\":\"$W\",\"displayTitle\":\"iPhone 18 Pro Max\"}" >/dev/null 2>&1
args="{\"sourceFilePath\":\"$1\",\"workspaceIdentifier\":\"$W\",\"displayMode\":\"interactive\",\"snapshotDelay\":2,\"timeout\":280,\"previewDefinitionIndexInFile\":${3:-0}}"
out=$(bun ~/.claude/scripts/limit.ts 300 bun ~/.claude/scripts/xcode-mcp.ts call RenderPreview "$args" 2>&1)
f=$(echo "$out" | grep -o '"path":"[^"]*png"' | head -1 | sed 's/"path":"//;s/"$//;s/\\//g')
[ -n "$f" ] || { echo "$out" | tail -5; exit 1; }
cp "$f" "$2"; echo "$2"
