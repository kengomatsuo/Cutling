#!/bin/sh
# Home Screen pass on the pool iPhone (iOS 27.2, 440x956 pt): jiggle, widget resize by its corner handle,
# widget move, icon drag from rest, then the layout put back. Recorded with simctl; touches stamped in events.log.
set -x
U="$DEVICE_QUEUE_UDID"
R=/Users/hafang/Repositories/Cutling/docs/research/grid-drag
S=$R/scripts; V=$R/sim/video2; mkdir -p "$V"
shot() { xcrun simctl io "$U" screenshot "$V/$1.png" >/dev/null 2>&1; echo "shot $1"; }
simslim enable "$U" widgets
axe button home --udid "$U"; sleep 1.5
axe tap --label "Don’t Allow" --udid "$U"; axe tap --label "Don't Allow" --udid "$U"; sleep 1
shot home-00-rest
axe describe-ui --udid "$U" > "$V/home-00-ax.json"

# 1. Enter jiggle by holding the wallpaper, then read where the resize handle is.
REC_DIR=$V sh $S/rec.sh start home-1-jiggle-resize
REC_DIR=$V sh $S/act.sh jiggle-hold touch -x 300 -y 650 --down --up --delay 1.6
sleep 1.5
axe tap --label "Don’t Allow" --udid "$U"; axe tap --label "Don't Allow" --udid "$U"; sleep 1
shot home-01-jiggle
axe describe-ui --udid "$U" > "$V/home-01-jiggle-ax.json"
# Maps small widget spans about x 31-205, y 95-268 pt; its handle sits on the lower-right corner.
REC_DIR=$V sh $S/act.sh resize-small-to-medium drag --start-x 199 --start-y 262 --end-x 405 --end-y 262 --hold 0.25 --duration 1.6 --steps 160
sleep 1.5
shot home-02-after-resize-1
REC_DIR=$V sh $S/act.sh resize-medium-to-large drag --start-x 403 --start-y 262 --end-x 405 --end-y 440 --hold 0.25 --duration 1.6 --steps 160
sleep 1.5
shot home-03-after-resize-2
REC_DIR=$V sh $S/act.sh resize-back-to-small drag --start-x 403 --start-y 440 --end-x 199 --end-y 262 --hold 0.25 --duration 2.0 --steps 200
sleep 1.5
shot home-04-after-resize-3
REC_DIR=$V sh $S/rec.sh stop

# 2. Move a widget inside jiggle mode: hold, carry across, let neighbours reflow, drop.
REC_DIR=$V sh $S/rec.sh start home-2-jiggle-move
REC_DIR=$V sh $S/act.sh move-calendar-widget drag --start-x 318 --start-y 180 --end-x 220 --end-y 560 --hold 0.6 --duration 2.0 --steps 200
sleep 1.5
shot home-05-after-move
REC_DIR=$V sh $S/act.sh move-calendar-back drag --start-x 220 --start-y 560 --end-x 318 --end-y 180 --hold 0.6 --duration 2.0 --steps 200
sleep 1.5
shot home-06-after-move-back
REC_DIR=$V sh $S/rec.sh stop

# 3. Leave jiggle, then drag an app icon straight from rest (hold, menu, pull away).
axe tap -x 220 -y 700 --udid "$U"; sleep 1.5
shot home-07-rest-again
REC_DIR=$V sh $S/rec.sh start home-3-icon-drag-from-rest
REC_DIR=$V sh $S/act.sh news-icon-hold-drag drag --start-x 367 --start-y 340 --end-x 367 --end-y 600 --hold 1.2 --duration 1.8 --steps 180
sleep 1.5
shot home-08-after-icon-drag
REC_DIR=$V sh $S/act.sh news-icon-back drag --start-x 367 --start-y 600 --end-x 367 --end-y 340 --hold 0.6 --duration 1.8 --steps 180
sleep 1.5
shot home-09-after-icon-back
REC_DIR=$V sh $S/rec.sh stop
axe tap -x 220 -y 700 --udid "$U"; sleep 1.2
axe button home --udid "$U"; sleep 1.2
shot home-10-end
echo done
