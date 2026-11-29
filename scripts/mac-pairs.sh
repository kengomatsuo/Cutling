#!/bin/bash
# Before and after pairs: <root>/pairs/<id>.png holds before-light, after-light, before-dark, after-dark side by side
# (before = the build before the rebuild, after = this one; the first window of each state, popovers and menus in <id>-*-1.png).
#   scripts/mac-pairs.sh <root>   (root has before/ and built/)
set -u
root="$1"; mkdir -p "$root/pairs"
for a in "$root"/built/*-light.png; do
  id="$(basename "$a" -light.png)"
  parts=()
  for mode in light dark; do
    b="$root/before/$id-$mode.png"; n="$root/built/$id-$mode.png"
    [ -f "$b" ] || b="null:"
    parts+=( \( "$b" -resize x640 -gravity north -background '#d8d8d8' -extent x660 -fill '#444' -font /System/Library/Fonts/Helvetica.ttc -pointsize 18 -annotate +8+2 "before $mode" \)
             \( "$n" -resize x640 -gravity north -background '#d8d8d8' -extent x660 -fill '#444' -font /System/Library/Fonts/Helvetica.ttc -pointsize 18 -annotate +8+2 "after $mode" \) )
  done
  magick "${parts[@]}" -background '#d8d8d8' +append "$root/pairs/$id.png" 2>/dev/null
done
ls "$root/pairs" | wc -l
