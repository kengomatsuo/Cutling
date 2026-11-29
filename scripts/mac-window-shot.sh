#!/bin/bash
# Captures windows of a Debug Mac build by id with screencapture -l, without taking the owner's screen:
#   scripts/mac-window-shot.sh <Cutling.app> <out-prefix> <wait seconds> [app arguments ...]
# Writes <out-prefix>-<window id>.png for every on-screen window of the app wider than 20 pt (status item included).
set -u
app="${1:?Cutling.app}"; prefix="${2:?out prefix}"; wait_s="${3:?seconds}"; shift 3
bin="$app/Contents/MacOS/$(defaults read "$app/Contents/Info" CFBundleExecutable)"
"$bin" -SNAPSHOT_MODE -SNAPSHOT_STORE "ws$$" "$@" >/dev/null 2>&1 &
pid=$!
sleep "$wait_s"
swift -e '
import CoreGraphics
let pid = Int32(CommandLine.arguments[1])!
for w in CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as! [[String: Any]] where (w[kCGWindowOwnerPID as String] as? Int32) == pid {
  let b = w[kCGWindowBounds as String] as! [String: Double]
  if b["Width"]! > 20 && b["Height"]! > 10 { print(w[kCGWindowNumber as String] as! Int, Int(b["X"]!), Int(b["Y"]!), Int(b["Width"]!), Int(b["Height"]!), w[kCGWindowLayer as String] as? Int ?? 0) }
}' "$pid" 2>/dev/null | while read wid x y w h layer; do screencapture -x -o -l "$wid" "$prefix-$wid.png" && echo "$prefix-$wid.png at $x,$y ${w}x$h layer $layer"; done
kill $pid 2>/dev/null; wait $pid 2>/dev/null
