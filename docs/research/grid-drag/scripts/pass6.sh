#!/bin/sh
# Pass 6: (a) calibration: the same axe drag as the resize run, on a Home Screen page swipe that tracks the finger 1:1;
# (b) system drag and drop with AXe's selected input route (the legacy route never started a drag session);
# (c) Shortcuts with six shortcuts: Select-mode drag, drag from rest, and a corner pull.
set -x
U="$DEVICE_QUEUE_UDID"
R=/Users/hafang/Repositories/Cutling/docs/research/grid-drag
S=$R/scripts; V=$R/sim/video6; mkdir -p "$V"; export REC_DIR=$V
shot() { xcrun simctl io "$U" screenshot "$V/$1.png" >/dev/null 2>&1; echo "shot $1"; }
ax() { axe describe-ui --udid "$U" > "$V/$1.json"; }
first() { python3 -I $S/tiles.py "$V/$1.json" "$2" "$3" | sed -n "${4:-1}p"; }
simslim enable "$U" widgets
simslim enable "$U" siri
xcrun simctl terminate "$U" com.apple.shortcuts
axe button home --udid "$U"; sleep 1.5; axe button home --udid "$U"; sleep 1.5
shot p6-00-rest; ax p6-00

# (a) Calibration: page swipe right-to-left with the resize run's exact timing, then back.
sh $S/rec.sh start c1-calibration-page-swipe
sh $S/act.sh c1-swipe drag --start-x 405 --start-y 700 --end-x 199 --end-y 700 --hold 0.4 --duration 2.4 --steps 240
sleep 2; sh $S/rec.sh stop
axe button home --udid "$U"; sleep 1.5

# (b) Home Screen icon drag in jiggle mode with the selected input route.
sh $S/act.sh jiggle-hold touch -x 300 -y 700 --down --up --delay 1.6
sleep 1.5; shot p6-01-jiggle; ax p6-01
set -- $(first p6-01 News 60); NX=$1; NY=$(( $2 - 12 ))
set -- $(first p6-01 Health 60); HX=$1; HY=$(( $2 - 12 ))
sh $S/rec.sh start r4-icon-move-jiggle-selected
sh $S/act.sh r4s-news-to-health drag --input-mode selected --start-x $NX --start-y $NY --end-x $HX --end-y $HY --hold 0.8 --duration 2.0 --steps 200
sleep 2; shot p6-02-after-move; ax p6-02
set -- $(first p6-02 News 60); NX2=$1; NY2=$(( $2 - 12 ))
sh $S/act.sh r4s-news-back drag --input-mode selected --start-x $NX2 --start-y $NY2 --end-x $NX --end-y $NY --hold 0.8 --duration 2.0 --steps 200
sleep 2; sh $S/rec.sh stop; shot p6-03-after-back
axe button home --udid "$U"; sleep 1.2; shot p6-04-page1
axe tap --label Done --udid "$U"; sleep 1.2; axe button home --udid "$U"; sleep 1.2; shot p6-05-home-end

# (c) Shortcuts: five more shortcuts with the + button (by its place: its label is also "New Shortcut").
xcrun simctl launch "$U" com.apple.shortcuts; sleep 5
axe tap --label Back --udid "$U"; sleep 2
shot s6-00-start; ax s6-00
for i in 1 2 3 4 5; do
  axe tap -x 220 -y 888 --udid "$U"; sleep 3
  axe tap --label Back --udid "$U"; sleep 2
done
shot s6-01-library; ax s6-01
set -- $(first s6-01 "New Shortcut" 100 1); T1X=$1; T1Y=$2; T1W=$3; T1H=$4
set -- $(first s6-01 "New Shortcut" 100 4); T4X=$1; T4Y=$2

# S2 from rest, selected input: hold 0.8 s then carry tile 1 to tile 4.
sh $S/rec.sh start s2-tile-drag-rest-selected
sh $S/act.sh s2s-drag drag --input-mode selected --start-x $T1X --start-y $T1Y --end-x $T4X --end-y $T4Y --hold 0.8 --duration 2.0 --steps 200
sleep 2.5; sh $S/rec.sh stop; shot s6-02-after-rest-drag; ax s6-02
axe tap -x 220 -y 40 --udid "$U"; sleep 1

# S3 in Select mode, selected input.
axe tap --label Select --udid "$U"; sleep 1.5; shot s6-03-select; ax s6-03
set -- $(first s6-03 "New Shortcut" 100 1); T1X=$1; T1Y=$2; T1W=$3; T1H=$4
set -- $(first s6-03 "New Shortcut" 100 4); T4X=$1; T4Y=$2
sh $S/rec.sh start s3-tile-drag-select-selected
sh $S/act.sh s3s-drag drag --input-mode selected --start-x $T1X --start-y $T1Y --end-x $T4X --end-y $T4Y --hold 0.6 --duration 2.0 --steps 200
sleep 2.5; sh $S/rec.sh stop; shot s6-04-after-select-drag; ax s6-04

# S4: pull tile 1's lower-right corner out in Select mode.
set -- $(first s6-04 "New Shortcut" 100 1); T1X=$1; T1Y=$2; T1W=$3; T1H=$4
CX=$(( T1X + T1W/2 - 6 )); CY=$(( T1Y + T1H/2 - 6 ))
sh $S/rec.sh start s4-tile-corner-pull-selected
sh $S/act.sh s4s-corner drag --input-mode selected --start-x $CX --start-y $CY --end-x $((CX+150)) --end-y $((CY+120)) --hold 0.6 --duration 2.0 --steps 200
sleep 2.5; sh $S/rec.sh stop; shot s6-05-after-corner; ax s6-05
axe tap --label Done --udid "$U"; sleep 1.5; shot s6-06-end
axe button home --udid "$U"
echo done
