#!/bin/bash
# Opens a menu of the picker through the accessibility API (no pointer) and captures the windows of the app with -l:
#   scripts/mac-picker-menu.sh <Cutling.app> <out.png> <needle> <press|showmenu> [app arguments ...]
#   needle: "More" or "New Cutling" (the header's menus), or the start of a row's text with showmenu (a row's context menu).
set -u
here="$(cd "$(dirname "$0")" && pwd)"
tool="${TMPDIR:-/tmp}/mac-picker-ax"
[ -x "$tool" ] || swiftc -O -o "$tool" "$here/mac-picker-ax.swift" || exit 1
app="${1:?Cutling.app}"; out="${2:?out.png}"; needle="${3:?needle}"; action="${4:?press|showmenu}"; shift 4
bin="$app/Contents/MacOS/$(defaults read "$app/Contents/Info" CFBundleExecutable)"
"$bin" -SNAPSHOT_MODE -SNAPSHOT_STORE "mp$$" -SNAPSHOT_SCREEN picker "$@" >/dev/null 2>&1 &
pid=$!
sleep 5
"$tool" "$pid" "$needle" "$action"
sleep 1.5
swift -e '
import CoreGraphics
let pid = Int32(CommandLine.arguments[1])!
for w in CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as! [[String: Any]] where (w[kCGWindowOwnerPID as String] as? Int32) == pid {
  let b = w[kCGWindowBounds as String] as! [String: Double]
  if b["Width"]! > 60 && b["Height"]! > 60 { print(w[kCGWindowNumber as String] as! Int, Int(b["X"]!), Int(b["Y"]!), Int(b["Width"]!), Int(b["Height"]!)) }
}' "$pid" 2>/dev/null | while read wid bx by bw bh; do screencapture -x -o -l "$wid" "${out%.png}-$wid.png" && echo "window $wid at $bx,$by ${bw}x$bh"; done
kill $pid 2>/dev/null; wait $pid 2>/dev/null
exit 0
