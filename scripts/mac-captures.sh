#!/bin/bash
# Shoots a Mac store capture in each store language from a Debug build of the Mac app, without taking the owner's screen:
#
#   scripts/mac-captures.sh <Cutling.app> <screen> <file> [locale ...]
#   scripts/mac-captures.sh build/dd/Build/Products/Debug/Cutling.app history 02_History.png
#
# <screen> is "history" (the picker on its History tab) or "picker" (Saved). Each language launches the app in
# -SNAPSHOT_MODE (a throwaway store, seeded, no sync or hotkey) with the picker open, reads the picker window with
# screencapture -l (no shadow, Retina pixels) into fastlane/screenshots_mac/raw/<locale>/<file>, and quits it.
# With no locales it shoots every folder in fastlane/screenshots_mac/raw. Then ./deploy.sh frame rebuilds the Mac frames.
set -u
repo="$(cd "$(dirname "$0")/.." && pwd)"
app="${1:?Cutling.app}"; screen="${2:?history|picker}"; file="${3:?file name}"; shift 3
bin="$app/Contents/MacOS/$(defaults read "$app/Contents/Info" CFBundleExecutable)"
locales=("$@")
[ ${#locales[@]} -eq 0 ] && locales=($(cd "$repo/fastlane/screenshots_mac/raw" && ls -d */ | tr -d /))
tab=saved; [ "$screen" = history ] && tab=history

# The picker window's id, from the window list of one process.
window_of() { swift -e '
import CoreGraphics
let pid = Int32(CommandLine.arguments[1])!
let list = CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as! [[String: Any]]
let mine = list.filter { ($0[kCGWindowOwnerPID as String] as? Int32) == pid && ($0[kCGWindowLayer as String] as? Int ?? 0) != 25 }
// The picker panel: on screen and taller than wide (the app also keeps a hidden 500 pt square window).
let sized = mine.filter { let b = $0[kCGWindowBounds as String] as! [String: Double]
  return ($0[kCGWindowIsOnscreen as String] as? Bool ?? false) && b["Width"]! > 200 && b["Height"]! > b["Width"]! }
if let w = sized.first { print(w[kCGWindowNumber as String] as! Int) }
' "$1" 2>/dev/null; }

failed=()
for loc in "${locales[@]}"; do
  lang="$loc"; [ "$loc" = no ] && lang=nb   # the app's lproj folders carry the store names, Norwegian as nb
  "$bin" -SNAPSHOT_MODE -SNAPSHOT_SCREEN "$screen" -SNAPSHOT_PICKER_TAB "$tab" \
    -AppleLanguages "($lang)" -AppleLocale "${loc//-/_}" >/dev/null 2>&1 &
  pid=$!
  id=""; for _ in $(seq 1 20); do sleep 1; id=$(window_of $pid); [ -n "$id" ] && break; done
  sleep 2
  out="$repo/fastlane/screenshots_mac/raw/$loc/$file"
  if [ -n "$id" ] && screencapture -x -o -l "$id" "$out"; then
    echo "$loc $(sips -g pixelWidth -g pixelHeight "$out" | awk '/pixel/{printf "%s ", $2}')"
  else
    echo "$loc FAILED (no picker window)"; failed+=("$loc")
  fi
  kill $pid 2>/dev/null; wait $pid 2>/dev/null
done
echo "done: $(( ${#locales[@]} - ${#failed[@]} ))/${#locales[@]}; failed: ${failed[*]:-none}"
[ ${#failed[@]} -eq 0 ]
