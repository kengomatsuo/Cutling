#!/bin/sh
# Pass 5: Home Screen moves with a long enough hold (a short hold in jiggle mode pages the Home Screen instead),
# then Shortcuts: make seven empty shortcuts and record hold, drag from rest, drag in Select mode, and a corner pull.
set -x
U="$DEVICE_QUEUE_UDID"
R=/Users/hafang/Repositories/Cutling/docs/research/grid-drag
S=$R/scripts; V=$R/sim/video5; mkdir -p "$V"; export REC_DIR=$V
shot() { xcrun simctl io "$U" screenshot "$V/$1.png" >/dev/null 2>&1; echo "shot $1"; }
ax() { axe describe-ui --udid "$U" > "$V/$1.json"; }
first() { python3 -I $S/tiles.py "$V/$1.json" "$2" "$3" | sed -n "${4:-1}p"; }   # cx cy w h of the n-th match

simslim enable "$U" widgets
simslim enable "$U" siri
xcrun simctl terminate "$U" com.apple.shortcuts
axe button home --udid "$U"; sleep 1.5; axe button home --udid "$U"; sleep 1.5
shot p5-00-rest; ax p5-00

# R6 first, from rest: hold News 1.0 s (menu), then pull down (drag lifts it and the page enters jiggle), then drop back.
set -- $(first p5-00 News 60); NX=$1; NY=$(( $2 - 12 ))
sh $S/rec.sh start r6-icon-drag-from-rest
sh $S/act.sh r6-news-hold-pull drag --start-x $NX --start-y $NY --end-x $NX --end-y $((NY+230)) --hold 1.0 --duration 1.8 --steps 180
sleep 2; shot p5-01-after-pull; ax p5-01
set -- $(first p5-01 News 60); NX2=$1; NY2=$(( $2 - 12 ))
sh $S/act.sh r6-news-back drag --start-x $NX2 --start-y $NY2 --end-x $NX --end-y $NY --hold 1.0 --duration 1.8 --steps 180
sleep 2; sh $S/rec.sh stop; shot p5-02-after-back; ax p5-02

# Make sure jiggle is on (the pull above may have left it on), on page one.
axe tap --label Done --udid "$U"; sleep 1; axe button home --udid "$U"; sleep 1.5
sh $S/act.sh jiggle-hold touch -x 300 -y 700 --down --up --delay 1.6
sleep 1.5; shot p5-03-jiggle; ax p5-03

# R4: News onto Health's slot (row 3 start) and back, hold 1.0 s so it lifts instead of paging.
set -- $(first p5-03 News 60); NX=$1; NY=$(( $2 - 12 ))
set -- $(first p5-03 Health 60); HX=$1; HY=$(( $2 - 12 ))
sh $S/rec.sh start r4-icon-move-jiggle
sh $S/act.sh r4-news-to-health drag --start-x $NX --start-y $NY --end-x $HX --end-y $HY --hold 1.0 --duration 2.0 --steps 200
sleep 2; shot p5-04-news-moved; ax p5-04
set -- $(first p5-04 News 60); NX2=$1; NY2=$(( $2 - 12 ))
sh $S/act.sh r4-news-back drag --start-x $NX2 --start-y $NY2 --end-x $NX --end-y $NY --hold 1.0 --duration 2.0 --steps 200
sleep 2; sh $S/rec.sh stop; shot p5-05-news-back; ax p5-05

# R5: Calendar widget down to the empty lower half and back.
set -- $(first p5-05 Calendar 150); CX=$1; CY=$(( $2 - 12 ))
sh $S/rec.sh start r5-widget-move-jiggle
sh $S/act.sh r5-calendar-down drag --start-x $CX --start-y $CY --end-x 120 --end-y 600 --hold 1.0 --duration 2.2 --steps 220
sleep 2; shot p5-06-calendar-down; ax p5-06
set -- $(first p5-06 Calendar 150); CX2=$1; CY2=$(( $2 - 12 ))
sh $S/act.sh r5-calendar-up drag --start-x $CX2 --start-y $CY2 --end-x $CX --end-y $CY --hold 1.0 --duration 2.2 --steps 220
sleep 2; sh $S/rec.sh stop; shot p5-07-calendar-up; ax p5-07
axe tap --label Done --udid "$U"; sleep 1.2; axe button home --udid "$U"; sleep 1.2; shot p5-08-home-end

# Shortcuts.
xcrun simctl launch "$U" com.apple.shortcuts; sleep 5
axe tap --label Back --udid "$U"; sleep 2
for i in 1 2 3 4 5 6 7; do
  axe tap --label "New Shortcut" --udid "$U"; sleep 3
  axe tap --label Back --udid "$U"; sleep 2
done
shot s5-00-library; ax s5-00
set -- $(first s5-00 "New Shortcut" 100 1); T1X=$1; T1Y=$2; T1W=$3; T1H=$4
set -- $(first s5-00 "New Shortcut" 100 4); T4X=$1; T4Y=$2

# S1: hold a tile 1.5 s and let go (menu or lift?).
sh $S/rec.sh start s1-tile-hold
sh $S/act.sh s1-hold touch -x $T1X -y $T1Y --down --up --delay 1.5
sleep 2; shot s5-01-after-hold; ax s5-01
axe tap -x 220 -y 40 --udid "$U"; sleep 1.5
sh $S/rec.sh stop

# S2: hold 0.8 s then drag tile 1 onto tile 4's place, from rest.
sh $S/rec.sh start s2-tile-drag-rest
sh $S/act.sh s2-drag drag --start-x $T1X --start-y $T1Y --end-x $T4X --end-y $T4Y --hold 0.8 --duration 2.0 --steps 200
sleep 2.5; sh $S/rec.sh stop; shot s5-02-after-drag; ax s5-02

# S3: Select mode, then drag tile 1 to tile 4's place.
axe tap --label Select --udid "$U"; sleep 1.5; shot s5-03-select; ax s5-03
set -- $(first s5-03 "New Shortcut" 100 1); T1X=$1; T1Y=$2; T1W=$3; T1H=$4
set -- $(first s5-03 "New Shortcut" 100 4); T4X=$1; T4Y=$2
sh $S/rec.sh start s3-tile-drag-select
sh $S/act.sh s3-drag drag --start-x $T1X --start-y $T1Y --end-x $T4X --end-y $T4Y --hold 0.6 --duration 2.0 --steps 200
sleep 2.5; sh $S/rec.sh stop; shot s5-04-after-select-drag; ax s5-04

# S4: try to resize: pull tile 1's lower-right corner outwards in Select mode.
set -- $(first s5-04 "New Shortcut" 100 1); T1X=$1; T1Y=$2; T1W=$3; T1H=$4
CX=$(( T1X + T1W/2 - 6 )); CY=$(( T1Y + T1H/2 - 6 ))
sh $S/rec.sh start s4-tile-corner-pull
sh $S/act.sh s4-corner drag --start-x $CX --start-y $CY --end-x $((CX+150)) --end-y $((CY+120)) --hold 0.6 --duration 2.0 --steps 200
sleep 2.5; sh $S/rec.sh stop; shot s5-05-after-corner; ax s5-05
axe tap --label Done --udid "$U"; sleep 1.5; shot s5-06-end
axe button home --udid "$U"
echo done
