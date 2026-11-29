#!/bin/bash
# Shoots today's picker (the app as built, not a mock) in states the store captures do not cover, the way
# scripts/mac-captures.sh does: a Debug build in -SNAPSHOT_MODE, its picker window read with screencapture -l.
#   capture-today.sh <Cutling.app> <out-folder>
set -u
app="${1:?Cutling.app}"; out="${2:?out folder}"
bin="$app/Contents/MacOS/$(defaults read "$app/Contents/Info" CFBundleExecutable)"
window_of() { swift -e '
import CoreGraphics
let pid = Int32(CommandLine.arguments[1])!
let list = CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as! [[String: Any]]
let mine = list.filter { ($0[kCGWindowOwnerPID as String] as? Int32) == pid && ($0[kCGWindowLayer as String] as? Int ?? 0) != 25 }
let sized = mine.filter { let b = $0[kCGWindowBounds as String] as! [String: Double]
  return ($0[kCGWindowIsOnscreen as String] as? Bool ?? false) && b["Width"]! > 200 && b["Height"]! > b["Width"]! }
if let w = sized.first { print(w[kCGWindowNumber as String] as! Int) }
' "$1" 2>/dev/null; }
shoot() { name="$1"; shift
  "$bin" -SNAPSHOT_MODE "$@" -AppleLanguages "(en)" -AppleLocale en_US >/dev/null 2>&1 &
  pid=$!; id=""; for _ in $(seq 1 20); do sleep 1; id=$(window_of $pid); [ -n "$id" ] && break; done
  sleep 3
  if [ -n "$id" ] && screencapture -x -o -l "$id" "$out/$name.png"; then echo "$name ok"; else echo "$name FAILED"; fi
  kill $pid 2>/dev/null; wait $pid 2>/dev/null; }
shoot today-fill-in      -SNAPSHOT_SCREEN fillin -FILLIN_TEST
shoot today-dark-pinned  -SNAPSHOT_SCREEN picker -SNAPSHOT_PINNED 3 -SNAPSHOT_DARK YES
shoot today-dark-history -SNAPSHOT_SCREEN picker -SNAPSHOT_PICKER_TAB history -SNAPSHOT_DARK YES
