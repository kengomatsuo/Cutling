#!/bin/sh
# Clean Home Screen pass after the Maps location prompt: answer it Don't Allow, put the layout back,
# then record resize, move and icon drags with no alert over them. Positions come from the accessibility tree.
set -x
U="$DEVICE_QUEUE_UDID"
R=/Users/hafang/Repositories/Cutling/docs/research/grid-drag
S=$R/scripts; V=$R/sim/video4; mkdir -p "$V"; export REC_DIR=$V
shot() { xcrun simctl io "$U" screenshot "$V/$1.png" >/dev/null 2>&1; echo "shot $1"; }
ax() { axe describe-ui --udid "$U" > "$V/$1.json"; }
pos() { r=$(python3 -I $S/ax.py "$V/$1.json" "$2" "$3"); [ -n "$r" ] || { echo "no $2 in $1"; exit 4; }; echo "$r"; }   # prints x y w h
simslim enable "$U" widgets
# The Maps widget asked for location; Don't Allow sits at about (145, 558) pt.
for i in 1 2 3 4 5; do
  ax h4-alert
  if grep -q "use your location" "$V/h4-alert.json"; then axe tap -x 146 -y 559 --udid "$U" || sleep 3; sleep 2; else break; fi
done
grep -q "use your location" "$V/h4-alert.json" && { echo "alert still up"; shot h4-alert-stuck; exit 3; }
shot h4-00-start; ax h4-00
axe button home --udid "$U"; sleep 1.5
# Jiggle.
sh $S/act.sh jiggle-hold touch -x 300 -y 700 --down --up --delay 1.6
sleep 1.5; shot h4-01-jiggle; ax h4-01
# Shrink Maps back to small if it is wider than a small widget, from its corner handle (x+w-11, y+h-33).
set -- $(pos h4-01 Maps 150); MX=$1; MY=$2; MW=$3; MH=$4
if [ "${MW:-0}" -gt 250 ]; then
  sh $S/act.sh restore-maps-small drag --start-x $((MX+MW-11)) --start-y $((MY+MH-33)) --end-x $((MX+170)) --end-y $((MY+MH-33)) --hold 0.3 --duration 1.6 --steps 160
  sleep 2; shot h4-02-maps-small; ax h4-02
fi
# Put the Calendar widget back at the top right if it is not there.
ax h4-03; set -- $(pos h4-03 Calendar 150); CX=$1; CY=$2
if [ "${CX:-0}" -lt 200 ] || [ "${CY:-0}" -gt 120 ]; then
  sh $S/act.sh restore-calendar drag --start-x $((CX+90)) --start-y $((CY+90)) --end-x 318 --end-y 180 --hold 0.6 --duration 1.6 --steps 160
  sleep 2; shot h4-04-calendar-back
fi
ax h4-05; shot h4-05-restored

# R1: resize Maps small -> medium -> large -> small, slow, each its own recording.
set -- $(pos h4-05 Maps 150); MX=$1; MY=$2; MW=$3; MH=$4; HX=$((MX+MW-11)); HY=$((MY+MH-33))
sh $S/rec.sh start r1-resize-small-medium
sh $S/act.sh r1-resize-small-medium drag --start-x $HX --start-y $HY --end-x 405 --end-y $HY --hold 0.4 --duration 2.4 --steps 240
sleep 2.5; sh $S/rec.sh stop; shot h4-06-medium; ax h4-06
set -- $(pos h4-06 Maps 150); MX=$1; MY=$2; MW=$3; MH=$4; HX=$((MX+MW-11)); HY=$((MY+MH-33))
sh $S/rec.sh start r2-resize-medium-large
sh $S/act.sh r2-resize-medium-large drag --start-x $HX --start-y $HY --end-x $HX --end-y $((HY+200)) --hold 0.4 --duration 2.4 --steps 240
sleep 2.5; sh $S/rec.sh stop; shot h4-07-large; ax h4-07
set -- $(pos h4-07 Maps 150); MX=$1; MY=$2; MW=$3; MH=$4; HX=$((MX+MW-11)); HY=$((MY+MH-33))
sh $S/rec.sh start r3-resize-large-small
sh $S/act.sh r3-resize-large-small drag --start-x $HX --start-y $HY --end-x $((MX+170)) --end-y $((MY+170)) --hold 0.4 --duration 2.4 --steps 240
sleep 2.5; sh $S/rec.sh stop; shot h4-08-small-again; ax h4-08

# R4: move the News icon in jiggle mode to the end of the next row and back (lift, carry, reflow, drop).
set -- $(pos h4-08 News 60); NX=$(( $1 + $3/2 )); NY=$(( $2 + 36 ))
sh $S/rec.sh start r4-icon-move-jiggle
sh $S/act.sh r4-news-to-row3 drag --start-x $NX --start-y $NY --end-x 70 --end-y $((NY+110)) --hold 0.5 --duration 2.0 --steps 200
sleep 2; shot h4-09-news-moved; ax h4-09
set -- $(pos h4-09 News 60); NX2=$(( $1 + $3/2 )); NY2=$(( $2 + 36 ))
sh $S/act.sh r4-news-back drag --start-x $NX2 --start-y $NY2 --end-x $NX --end-y $NY --hold 0.5 --duration 2.0 --steps 200
sleep 2; sh $S/rec.sh stop; shot h4-10-news-back

# R5: move the Calendar widget across the page and back in jiggle mode.
ax h4-10; set -- $(pos h4-10 Calendar 150); CX=$(( $1 + 90 )); CY=$(( $2 + 90 ))
sh $S/rec.sh start r5-widget-move-jiggle
sh $S/act.sh r5-calendar-down drag --start-x $CX --start-y $CY --end-x 120 --end-y 560 --hold 0.5 --duration 2.2 --steps 220
sleep 2; shot h4-11-calendar-down; ax h4-11
set -- $(pos h4-11 Calendar 150); CX2=$(( $1 + 90 )); CY2=$(( $2 + 90 ))
sh $S/act.sh r5-calendar-up drag --start-x $CX2 --start-y $CY2 --end-x $CX --end-y $CY --hold 0.5 --duration 2.2 --steps 220
sleep 2; sh $S/rec.sh stop; shot h4-12-calendar-up

# Leave jiggle with Done.
axe tap --label Done --udid "$U"; sleep 1.5; shot h4-13-rest; ax h4-13

# R6: from rest, hold the News icon (menu) and pull it away (drag starts, Home Screen enters jiggle), then drop it back.
set -- $(pos h4-13 News 60); NX=$(( $1 + $3/2 )); NY=$(( $2 + 36 ))
sh $S/rec.sh start r6-icon-drag-from-rest
sh $S/act.sh r6-news-hold-pull drag --start-x $NX --start-y $NY --end-x $NX --end-y $((NY+220)) --hold 1.0 --duration 1.8 --steps 180
sleep 2; shot h4-14-after-pull; ax h4-14
set -- $(pos h4-14 News 60); NX2=$(( $1 + $3/2 )); NY2=$(( $2 + 36 ))
sh $S/act.sh r6-news-back drag --start-x $NX2 --start-y $NY2 --end-x $NX --end-y $NY --hold 0.5 --duration 1.8 --steps 180
sleep 2; sh $S/rec.sh stop; shot h4-15-after-back
axe tap --label Done --udid "$U"; sleep 1.2
axe button home --udid "$U"; sleep 1.2; shot h4-16-end

# Shortcuts: make the first shortcut and read the editor's labels.
xcrun simctl launch "$U" com.apple.shortcuts; sleep 5; shot s3-00-launch
axe tap --label "New Shortcut" --udid "$U"; sleep 3; shot s3-01-editor; ax s3-01
axe tap --label Done --udid "$U"; sleep 2; shot s3-02-after-done; ax s3-02
echo done
