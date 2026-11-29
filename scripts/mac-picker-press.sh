#!/bin/bash
# Presses the REAL menu bar status item of a Debug build through the accessibility API (AXPress on the app's extras-menu-bar
# item: the owner's pointer does not move) and captures the popover that opens, with -l (the owner's screen is never captured):
#   scripts/mac-picker-press.sh <Cutling.app> <out.png> [app arguments ...]
# The shell needs Accessibility trust. (A CGEvent mouse click at the item never reached any status item on the Mac this was
# built on, not even a bare NSStatusItem, so it is not used.)
set -u
here="$(cd "$(dirname "$0")" && pwd)"
tool="${TMPDIR:-/tmp}/mac-picker-press"
[ -x "$tool" ] || swiftc -O -o "$tool" "$here/mac-picker-press.swift" || exit 1
app="${1:?Cutling.app}"; out="${2:?out.png}"; shift 2
bin="$app/Contents/MacOS/$(defaults read "$app/Contents/Info" CFBundleExecutable)"
"$bin" -SNAPSHOT_MODE -SNAPSHOT_STORE "mp$$" -SNAPSHOT_SCREEN statusitem "$@" >/dev/null 2>&1 &
pid=$!
sleep 4
"$tool" "$pid" | grep -E "press|items"
sleep 2.5
swift -e '
import CoreGraphics
let pid = Int32(CommandLine.arguments[1])!
for w in CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as! [[String: Any]] where (w[kCGWindowOwnerPID as String] as? Int32) == pid {
  let b = w[kCGWindowBounds as String] as! [String: Double]
  if b["Width"]! > 100 && b["Height"]! > 100 { print(w[kCGWindowNumber as String] as! Int, Int(b["X"]!), Int(b["Y"]!), Int(b["Width"]!), Int(b["Height"]!)) }
}' "$pid" 2>/dev/null | tee "$out.windows" | while read wid bx by bw bh; do screencapture -x -o -l "$wid" "${out%.png}-$wid.png" && echo "window $wid at $bx,$by ${bw}x$bh -> ${out%.png}-$wid.png"; done
[ -s "$out.windows" ] || echo "NO POPOVER WINDOW"
if [ -n "${BACKDROP_SHOT:-}" ]; then
  # With -SNAPSHOT_BACKDROP: the popover over the app's own picture (700 by 800 at the top right, above every ordinary window,
  # under the menu bar), region (915,34 460x600) lying inside it. Look at the picture before keeping it.
  screencapture -x -R915,34,460,600 "${out%.png}-glass.png" && echo "glass -> ${out%.png}-glass.png"
fi
rm -f "$out.windows"
kill $pid 2>/dev/null; wait $pid 2>/dev/null
exit 0
