#!/bin/sh
# rec.sh start <name> | stop    -- simctl screen recording of the pool iPhone into sim/video/<name>.mp4
# Every step logs a wall-clock stamp to sim/video/events.log so frames can be lined up with touches.
U=626CECA3-66AF-4284-921F-C7A8FD05FA08
V=${REC_DIR:-/Users/hafang/Repositories/Cutling/docs/research/grid-drag/sim/video}
mkdir -p "$V"
now() { python3 -I -c 'import time;print("%.3f"%time.time())'; }
case "$1" in
  start)
    echo "$(now) rec-start $2" >> "$V/events.log"
    nohup xcrun simctl io "$U" recordVideo --codec=h264 --force "$V/$2.mp4" > "$V/$2.reclog" 2>&1 &
    echo $! > "$V/rec.pid"; sleep 1.5; echo "$(now) rec-running $2" >> "$V/events.log" ;;
  stop)
    sleep 0.8; kill -INT "$(cat "$V/rec.pid")"; sleep 2; echo "$(now) rec-stop" >> "$V/events.log"; ls -la "$V" ;;
esac
