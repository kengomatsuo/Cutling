#!/bin/sh
# lease-steps.sh <step>: the scripted halves of the leased run; the drags between them come from the simulator MCP's touch_path.
U=626CECA3-66AF-4284-921F-C7A8FD05FA08
R=/Users/hafang/Repositories/Cutling/docs/research/grid-drag
S=$R/scripts; V=$R/sim/video7; mkdir -p "$V"; export REC_DIR=$V
shot() { xcrun simctl io "$U" screenshot "$V/$1.png" >/dev/null 2>&1; echo "shot $1"; }
ax() { axe describe-ui --udid "$U" > "$V/$1.json"; }
first() { python3 -I $S/tiles.py "$V/$1.json" "$2" "$3" | sed -n "${4:-1}p"; }
case "$1" in
  home-jiggle)
    simslim enable "$U" widgets >/dev/null 2>&1
    axe button home --udid "$U"; sleep 1.2; axe button home --udid "$U"; sleep 1.2
    sh $S/rec.sh start r7-home-move
    sh $S/act.sh jiggle-hold touch -x 300 -y 700 --down --up --delay 1.6
    sleep 1.2; shot l-01-jiggle; ax l-01; first l-01 News 60; first l-01 Health 60; first l-01 Calendar 150 ;;
  after-move)
    sleep 1; shot "l-$2"; ax "l-$2"; first "l-$2" News 60; first "l-$2" Calendar 150 ;;
  home-end)
    sh $S/rec.sh stop; axe tap --label Done --udid "$U"; sleep 1; axe button home --udid "$U"; sleep 1; shot l-09-home-end ;;
  shortcuts-dup)
    simslim enable "$U" siri >/dev/null 2>&1
    xcrun simctl launch "$U" com.apple.shortcuts; sleep 4
    for i in 1 2 3; do
      axe touch -x 117 -y 228 --down --up --delay 1.2 --udid "$U"; sleep 1
      axe tap --label Duplicate --udid "$U"; sleep 2
      axe tap --label Back --udid "$U" 2>/dev/null; sleep 1.5
    done
    shot l-10-library; ax l-10; python3 -I $S/tiles.py "$V/l-10.json" "New Shortcut" 100
    sh $S/rec.sh start r8-shortcuts-move ;;
  shortcuts-end)
    sleep 1; sh $S/rec.sh stop; shot "l-$2"; ax "l-$2"; python3 -I $S/tiles.py "$V/l-$2.json" "New Shortcut" 100 ;;
esac
