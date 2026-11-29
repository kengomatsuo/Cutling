#!/bin/bash
# One capture of the Mac picker from a Debug build, without taking the owner's screen (same method as mac-captures.sh):
#   scripts/mac-picker-shot.sh <Cutling.app> <out.png> [app arguments ...]
#   SCREEN=popover shoots the menu bar popover instead of the shortcut's panel.
#   scripts/mac-picker-shot.sh build/Cutling.app /tmp/a.png -SNAPSHOT_PINNED 3 -SNAPSHOT_SELECT 1 -SNAPSHOT_DARK YES
set -u
app="${1:?Cutling.app}"; out="${2:?out.png}"; shift 2
bin="$app/Contents/MacOS/$(defaults read "$app/Contents/Info" CFBundleExecutable)"
"$bin" -SNAPSHOT_MODE -SNAPSHOT_STORE "mp$$" -SNAPSHOT_SCREEN "${SCREEN:-picker}" "$@" >/dev/null 2>&1 &
pid=$!
id=""
for _ in $(seq 1 20); do
  sleep 1
  id=$(swift -e '
import CoreGraphics
let pid = Int32(CommandLine.arguments[1])!
let list = CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as! [[String: Any]]
let mine = list.filter { ($0[kCGWindowOwnerPID as String] as? Int32) == pid && ($0[kCGWindowLayer as String] as? Int ?? 0) != 25 }
let sized = mine.filter { let b = $0[kCGWindowBounds as String] as! [String: Double]
  return ($0[kCGWindowIsOnscreen as String] as? Bool ?? false) && b["Width"]! > 200 && b["Height"]! > b["Width"]! }
if let w = sized.first { print(w[kCGWindowNumber as String] as! Int) }
' "$pid" 2>/dev/null)
  [ -n "$id" ] && break
done
sleep 3
if [ -n "${ALL:-}" ]; then
  # Every other window of the app (a preview popover, a menu) beside the panel: <out>-<window id>.png, bounds printed.
  swift -e '
import CoreGraphics
let pid = Int32(CommandLine.arguments[1])!
for w in CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as! [[String: Any]] where (w[kCGWindowOwnerPID as String] as? Int32) == pid {
  let b = w[kCGWindowBounds as String] as! [String: Double]
  if b["Width"]! > 100 && b["Height"]! > 60 { print(w[kCGWindowNumber as String] as! Int, Int(b["X"]!), Int(b["Y"]!), Int(b["Width"]!), Int(b["Height"]!)) }
}' "$pid" 2>/dev/null | while read wid x y w h; do screencapture -x -o -l "$wid" "${out%.png}-$wid.png" && echo "window $wid at $x,$y ${w}x$h"; done
fi
if [ -n "$id" ] && screencapture -x -o -l "$id" "$out"; then echo "$out"; else echo "FAILED"; fi
kill $pid 2>/dev/null; wait $pid 2>/dev/null
