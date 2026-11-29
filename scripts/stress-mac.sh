#!/bin/bash
# Captures every Mac surface that draws a cutling with the stress seed (Cutling/StressSeedData.swift), from a Debug build and
# without taking the owner's screen (mac-window-shot.sh / mac-picker-shot.sh methods):
#   scripts/stress-mac.sh <Cutling.app> <out folder> [light|dark]
# Shots: picker (Saved at several scroll positions, History, previews), the editor for the cases that break layouts, the image
# editor, Recently Deleted and Settings. STRESS_MAX=1 seeds up to the store's caps.
set -u
app="${1:?Cutling.app}"; out="${2:?out folder}"; tag="${3:-light}"
here="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$out"
# One Cutling at a time on this Mac (a second copy puts a second icon in the owner's menu bar): quit every copy before a launch
# and as soon as its capture is done.
# Matched by path, never by name: a simulator's Cutling is a process of the same name, and a queue job is driving it.
mac_app="Cutling.app/Contents/MacOS/Cutling"
run() {
  pkill -f "$mac_app"; while pgrep -f "$mac_app" >/dev/null; do sleep 0.5; done
  "$@"
  pkill -f "$mac_app"; while pgrep -f "$mac_app" >/dev/null; do sleep 0.5; done
}
# The owner's clipboard is never written (a snapshot run picks onto a private pasteboard); say so if it changed during the run.
clip_before="$(pbpaste | shasum)"
trap '[ "$(pbpaste | shasum)" = "$clip_before" ] || echo "WARNING: the general pasteboard changed during this run (another app may have copied)" >&2' EXIT
aqua=YES; dark=NO; [ "$tag" = dark ] && { dark=YES; aqua=NO; }
# The Mac itself may be dark: light needs the app pinned to Aqua, as win-shots.sh does.
seed=(-NSRequiresAquaSystemAppearance "$aqua" -SNAPSHOT_STRESS -SNAPSHOT_DARK "$dark")
[ "${STRESS_MAX:-0}" = 1 ] && seed+=(-STRESS_MAX)

# The picker: Saved from the top and scrolled by selecting a row far down, History, one row's preview.
for n in 0 8 16 24 29 36 42; do
  WAIT=6 run "$here/mac-picker-shot.sh" "$app" "$out/picker-saved-$n-$tag.png" "${seed[@]}" -SNAPSHOT_SELECT "$n" >/dev/null 2>&1
done
WAIT=6 run "$here/mac-picker-shot.sh" "$app" "$out/picker-history-$tag.png" "${seed[@]}" -SNAPSHOT_PICKER_TAB history >/dev/null 2>&1
for n in 0 1 2 6 7 9 23 25 32; do
  ALL=1 WAIT=6 run "$here/mac-picker-shot.sh" "$app" "$out/preview-$n-$tag.png" "${seed[@]}" -SNAPSHOT_SELECT "$n" -SNAPSHOT_PREVIEW >/dev/null 2>&1
done
# The panel's capture holds its preview popover; the popover's own copy (<name>-<window id>.png) adds nothing.
rm -f "$out"/preview-*-"$tag"-[0-9]*.png

# The editor window, text cases by position in the stress set, then picture cases by position among the pictures.
shoot() { # name screen at [more args]
  rm -f "$out/$1-$tag"-*.png
  SCREEN="$2" run "$here/mac-window-shot.sh" "$app" "$out/$1-$tag" 8 -SNAPSHOT_SCREEN "$2" "${seed[@]}" -SNAPSHOT_EDIT_AT "$3" "${@:4}" >/dev/null 2>&1
}
for n in 0 1 6 7 19 23 24 25; do shoot "editor-text-$n" editor "$n"; done
for n in 0 2 4 5 9 10 11 12; do shoot "editor-image-$n" editImage "$n"; done
shoot deleted deleted 0
shoot settings-storage settings 0 -SNAPSHOT_SETTINGS_TAB storage
ls "$out" | wc -l
