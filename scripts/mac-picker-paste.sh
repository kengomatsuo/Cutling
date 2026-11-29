#!/bin/bash
# Paste Directly, end to end, into TextEdit: opens an empty TextEdit document (it comes to the front for about 20 seconds),
# opens the picker the way the shortcut does (-SNAPSHOT_SCREEN paste), sends Down and Return to it, and reads what landed in the
# document through the accessibility API. Refuses to run if TextEdit is already open, so nothing of the owner's is ever pasted into.
#   scripts/mac-picker-paste.sh <Cutling.app> <out-prefix> [extra app arguments ...]   (KEYS="return return return" -FILLIN_TEST walks a fill-in)
set -u
here="$(cd "$(dirname "$0")" && pwd)"
app="${1:?Cutling.app}"; out="${2:?out prefix}"; shift 2
bin="$app/Contents/MacOS/$(defaults read "$app/Contents/Info" CFBundleExecutable)"
if pgrep -x TextEdit >/dev/null; then echo "TextEdit is already open: not touching it"; exit 1; fi
axtext="${TMPDIR:-/tmp}/mac-picker-axtext"
[ -x "$axtext" ] || swiftc -O -o "$axtext" "$here/mac-picker-axtext.swift" || exit 1
doc="$(mktemp -d)/paste-target.txt"; : > "$doc"
open -a TextEdit "$doc"
sleep 3
te=$(pgrep -x TextEdit | head -1)
front=$(lsappinfo front | head -1)
echo "TextEdit pid $te; frontmost app: $(lsappinfo info -only name $front 2>/dev/null)"
"$bin" -SNAPSHOT_MODE -SNAPSHOT_STORE "mp$$" -SNAPSHOT_SCREEN paste -pasteDirectly YES -SNAPSHOT_KEYS "${KEYS:-down wait return}" "$@" >/dev/null 2>&1 &
pid=$!
sleep "${CAPTURE_AT:-6}"   # the panel is up and has said Paste; capture it
swift -e '
import CoreGraphics
let pid = Int32(CommandLine.arguments[1])!
for w in CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as! [[String: Any]] where (w[kCGWindowOwnerPID as String] as? Int32) == pid {
  let b = w[kCGWindowBounds as String] as! [String: Double]
  if b["Width"]! == 400 && b["Height"]! == 560 { print(w[kCGWindowNumber as String] as! Int) }
}' "$pid" 2>/dev/null | head -1 | while read wid; do screencapture -x -o -l "$wid" "$out-panel.png" && echo "panel -> $out-panel.png"; done
sleep "${AFTER:-8}"   # Return, the paste, and the arrow keys
if [ -n "${MARK:-}" ]; then
  # Types one character into whatever has the caret in TextEdit, so the text shows where the caret was left (MARK=1).
  osascript -e 'tell application "System Events" to keystroke "|"' 2>/dev/null; sleep 1
fi
echo "--- TextEdit now holds:"
"$axtext" "$te" 2>&1
echo "---"
swift -e '
import CoreGraphics
let pid = Int32(CommandLine.arguments[1])!
for w in CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as! [[String: Any]] where (w[kCGWindowOwnerPID as String] as? Int32) == pid {
  let b = w[kCGWindowBounds as String] as! [String: Double]
  if b["Width"]! > 200 && b["Height"]! > 100 { print(w[kCGWindowNumber as String] as! Int) }
}' "$te" 2>/dev/null | head -1 | while read wid; do screencapture -x -o -l "$wid" "$out-textedit.png" && echo "textedit -> $out-textedit.png"; done
kill $pid 2>/dev/null; wait $pid 2>/dev/null
kill $te 2>/dev/null
exit 0
