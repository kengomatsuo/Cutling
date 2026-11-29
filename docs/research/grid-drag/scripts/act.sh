#!/bin/sh
# act.sh <label> <axe args...>  -- runs one axe input on the pool iPhone and stamps start and end in sim/video/events.log
U=626CECA3-66AF-4284-921F-C7A8FD05FA08
V=${REC_DIR:-/Users/hafang/Repositories/Cutling/docs/research/grid-drag/sim/video}
mkdir -p "$V"
now() { python3 -I -c 'import time;print("%.3f"%time.time())'; }
L="$1"; shift
echo "$(now) start $L axe $*" >> "$V/events.log"
axe "$@" --udid "$U"
echo "$(now) end $L" >> "$V/events.log"
