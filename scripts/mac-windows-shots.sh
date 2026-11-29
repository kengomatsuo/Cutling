#!/bin/bash
# Captures every reimagined Mac window state, light and dark, from a Debug build (docs/plans/mac-windows):
#   scripts/mac-windows-shots.sh <Cutling.app> <out dir>
# Writes <out dir>/<state id>-<light|dark>.png (the window only, screencapture -l, nothing takes the screen).
set -u
app="${1:?Cutling.app}"; out="${2:?out dir}"; mkdir -p "$out"
here="$(cd "$(dirname "$0")" && pwd)"
shoot() { # id wait args...
  local id="$1" wait_s="$2"; shift 2
  for mode in light dark; do
    local extra=(); [ "$mode" = dark ] && extra=(-SNAPSHOT_DARK YES)
    local tmp; tmp="$(mktemp -d)"
    "$here/mac-window-shot.sh" "$app" "$tmp/w" "$wait_s" "$@" ${extra[@]+"${extra[@]}"} >/dev/null 2>&1
    # The largest capture is the window; menus and the hidden anchor are smaller.
    local best; best="$(ls -S "$tmp"/w-*.png 2>/dev/null | head -1)"
    [ -n "$best" ] && cp "$best" "$out/$id-$mode.png" && echo "$id-$mode"
    rm -rf "$tmp"
  done
}
shoot R-01-list 5 -SNAPSHOT_SCREEN deleted -SNAPSHOT_DELETED 5
shoot R-05-empty 5 -SNAPSHOT_SCREEN deleted
shoot R-06-many 5 -SNAPSHOT_SCREEN deleted -SNAPSHOT_DELETED 40
shoot S-01-general 5 -SNAPSHOT_SCREEN settings -UnlockAsNewUser
shoot S-02-general-unlocked 5 -SNAPSHOT_SCREEN settings
shoot S-10-clipboard 5 -SNAPSHOT_SCREEN settings -SNAPSHOT_SETTINGS_TAB clipboard
shoot S-11-clipboard-paste-on 5 -SNAPSHOT_SCREEN settings -SNAPSHOT_SETTINGS_TAB clipboard -pasteDirectly YES
shoot S-20-icloud-off 5 -SNAPSHOT_SCREEN settings -SNAPSHOT_SETTINGS_TAB icloud
shoot S-30-storage 5 -SNAPSHOT_SCREEN settings -SNAPSHOT_SETTINGS_TAB storage -SNAPSHOT_IMAGES
shoot S-32-storage-empty 5 -SNAPSHOT_SCREEN settings -SNAPSHOT_SETTINGS_TAB storage
shoot E-01-edit-text 6 -SNAPSHOT_SCREEN editor
shoot E-02-new-text 6 -SNAPSHOT_SCREEN newText
shoot E-12-new-image 6 -SNAPSHOT_SCREEN newImage
shoot E-13-edit-image 6 -SNAPSHOT_SCREEN editImage -SNAPSHOT_IMAGES
shoot W-01-welcome 5 -SNAPSHOT_SCREEN welcome
shoot W-02-set-up 5 -SNAPSHOT_SCREEN welcome -SNAPSHOT_WELCOME_STEP 1
shoot U-01-ask 7 -UnlockMacWindow -UnlockAsNewUser -UnlockMacCutlings 5
shoot U-02-ask-3 7 -UnlockMacWindow -UnlockAsNewUser -UnlockMacCutlings 3
shoot H-01-hint 6 -SNAPSHOT_SCREEN hint -hasSeenMenuBarHint NO -showMenuBarIcon YES
